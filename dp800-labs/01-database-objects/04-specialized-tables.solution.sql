-- Table of contents
-- Initial Setup
-- Task 1 - Configure memory-optimized storage
-- Task 2 - Create memory-optimized sessions
-- Task 3 - Create a social graph
-- Task 4 - Read remote product data

-- Initial Setup
-- M1-04 solution. Run once in Dp800Lab on Windows or Linux.
USE Dp800Lab;
GO

-- Task 1 - Configure memory-optimized storage
IF NOT EXISTS (SELECT 1 FROM sys.filegroups WHERE type = 'FX')
    ALTER DATABASE Dp800Lab ADD FILEGROUP LabInMemory CONTAINS MEMORY_OPTIMIZED_DATA;
DECLARE @Filegroup sysname = (SELECT name FROM sys.filegroups WHERE type = 'FX');
IF NOT EXISTS (SELECT 1 FROM sys.database_files AS f JOIN sys.filegroups AS g
               ON f.data_space_id = g.data_space_id WHERE g.name = @Filegroup)
BEGIN
    DECLARE @ContainerPath nvarchar(4000) = CONCAT(
        CONVERT(nvarchar(4000), SERVERPROPERTY('InstanceDefaultDataPath')), DB_NAME(), N'_InMemory');
    DECLARE @Command nvarchar(max) = N'ALTER DATABASE ' + QUOTENAME(DB_NAME())
        + N' ADD FILE (NAME = LabInMemoryContainer, FILENAME = N'''
        + REPLACE(@ContainerPath, N'''', N'''''') + N''') TO FILEGROUP ' + QUOTENAME(@Filegroup) + N';';
    EXEC sys.sp_executesql @Command;
END;
GO


-- Task 2 - Create memory-optimized sessions
-- SCHEMA_ONLY is suitable for disposable sessions. Rows are lost when the engine restarts.
CREATE TABLE dbo.VolatileSession
(
    SessionId int NOT NULL PRIMARY KEY NONCLUSTERED HASH WITH (BUCKET_COUNT = 1024),
    ExpiresAt datetime2(0) NOT NULL
) WITH (MEMORY_OPTIMIZED = ON, DURABILITY = SCHEMA_ONLY);

-- SCHEMA_AND_DATA keeps session data across a restart when that state is required.
CREATE TABLE dbo.DurableSession
(
    SessionId int NOT NULL PRIMARY KEY NONCLUSTERED,
    ExpiresAt datetime2(0) NOT NULL
) WITH (MEMORY_OPTIMIZED = ON, DURABILITY = SCHEMA_AND_DATA);
GO
CREATE OR ALTER PROCEDURE dbo.PutVolatileSession
    @SessionId int, @ExpiresAt datetime2(0)
WITH NATIVE_COMPILATION, SCHEMABINDING, EXECUTE AS OWNER
AS
BEGIN ATOMIC WITH (TRANSACTION ISOLATION LEVEL = SNAPSHOT, LANGUAGE = N'us_english')
    INSERT dbo.VolatileSession (SessionId, ExpiresAt) VALUES (@SessionId, @ExpiresAt);
END;
GO
EXEC dbo.PutVolatileSession @SessionId = 1, @ExpiresAt = '2026-12-01T12:00:00';
INSERT dbo.DurableSession VALUES (1, '2026-12-01T12:00:00');


-- Task 3 - Create a social graph
-- Graph tables suit relationship traversal. The edge constraint fixes valid endpoint types.
CREATE TABLE dbo.Person
(
    PersonId int NOT NULL PRIMARY KEY,
    Name nvarchar(50) NOT NULL UNIQUE
) AS NODE;
CREATE TABLE dbo.Follows
(
    CONSTRAINT EC_Follows_Person CONNECTION (dbo.Person TO dbo.Person)
) AS EDGE;
CREATE UNIQUE INDEX UX_Follows_Endpoints ON dbo.Follows ($from_id, $to_id);

INSERT dbo.Person (PersonId, Name)
VALUES (1,N'Alice'),(2,N'Ben'),(3,N'Cara'),(4,N'Dev'),(5,N'Eva'),(6,N'Finn'),
       (7,N'Gia'),(8,N'Hana'),(9,N'Ike'),(10,N'Jo'),(11,N'Kai'),(12,N'Lea'),
       (13,N'Moe'),(14,N'Nia'),(15,N'Omar'),(16,N'Pia'),(17,N'Quin'),
       (18,N'Rae'),(19,N'Sam'),(20,N'Tia');

INSERT dbo.Follows ($from_id, $to_id)
SELECT src.$node_id, dst.$node_id
FROM (VALUES (1,2),(1,3),(2,1),(2,4),(3,4),(3,5),(4,6),(5,7),(6,8),(7,9),
             (8,10),(9,11),(10,12),(11,13),(12,14),(13,15),(14,16),(15,17),
             (16,18),(17,19),(18,20)) e(FromId, ToId)
JOIN dbo.Person AS src ON src.PersonId = e.FromId
JOIN dbo.Person AS dst ON dst.PersonId = e.ToId;


-- Task 4 - Read remote product data
/*
An external table gives a reusable schema over remote files. OPENROWSET suits one-off reads.
SQL Server 2025 handles Parquet/Blob Storage natively without installing the PolyBase query service.
Create a database master key if missing, using a locally chosen password.
See https://learn.microsoft.com/sql/relational-databases/polybase/overview
Supply a short-lived read-only SAS without its leading question mark.
CREATE DATABASE SCOPED CREDENTIAL LabBlobRead
    WITH IDENTITY = 'SHARED ACCESS SIGNATURE', SECRET = '<read-only SAS>';
CREATE EXTERNAL DATA SOURCE LabBlob WITH
    (LOCATION = 'abs://container@account.blob.core.windows.net', CREDENTIAL = LabBlobRead);
CREATE EXTERNAL FILE FORMAT LabParquet WITH (FORMAT_TYPE = PARQUET);
CREATE EXTERNAL TABLE dbo.RemoteProducts (ProductId int, Sku varchar(24))
    WITH (LOCATION = '/products.parquet', DATA_SOURCE = LabBlob, FILE_FORMAT = LabParquet);
SELECT ProductId, Sku FROM dbo.RemoteProducts;

On endpoints supporting Parquet in OPENROWSET, use the appropriate blob data source.
SELECT p.ProductId, p.Sku
FROM OPENROWSET(BULK 'products.parquet', DATA_SOURCE = 'LabBlob', FORMAT = 'PARQUET')
WITH (ProductId int, Sku varchar(24)) AS p;
*/
