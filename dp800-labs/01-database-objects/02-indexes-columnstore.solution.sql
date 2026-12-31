-- Table of contents
-- Initial Setup
-- Task 1 - Create benchmark data
-- Task 2 - Run baseline reports
-- Task 3 - Create a covering rowstore index
-- Task 4 - Create a filtered index
-- Task 5 - Create a columnstore index
-- Task 6 - Compare configurations

-- Initial Setup
-- M1-02 solution. Run in a SQL client that handles GO. Enable actual execution plans.
-- A benchmark table holds the million rows separately from the transactional lab fixtures.
USE Dp800Lab;
GO
SET ANSI_NULLS, ANSI_PADDING, ANSI_WARNINGS, ARITHABORT, CONCAT_NULL_YIELDS_NULL, QUOTED_IDENTIFIER ON;
SET NUMERIC_ROUNDABORT OFF;
GO
IF SCHEMA_ID(N'sales') IS NULL EXEC(N'CREATE SCHEMA sales AUTHORIZATION dbo;');
GO

-- Task 1 - Create benchmark data
DROP TABLE IF EXISTS sales.OrderLineBenchmark;

CREATE TABLE sales.OrderLineBenchmark
(
    LineId int NOT NULL CONSTRAINT PK_OrderLineBenchmark PRIMARY KEY CLUSTERED,
    OrderId int NOT NULL,
    ProductId int NOT NULL,
    IsOpen bit NOT NULL,
    Quantity int NOT NULL,
    UnitPrice decimal(19,4) NOT NULL
);

INSERT sales.OrderLineBenchmark (LineId, OrderId, ProductId, IsOpen, Quantity, UnitPrice)
SELECT value, 1 + (value - 1) / 5, 1 + value % 200,
       IIF(((value - 1) / 5) % 10 = 8, 1, 0), 1 + value % 5, 5.00 + value % 1000 / 10.00
FROM GENERATE_SERIES(1, 1000000);
GO

-- Task 2 - Run baseline reports
-- Keep both query texts and parameters constant. Warm each configuration before recording
-- its next execution. RECOMPILE lets the optimizer consider the current indexes.
DECLARE @Point nvarchar(max) = N'
    SELECT LineId, ProductId, Quantity, UnitPrice
    FROM sales.OrderLineBenchmark
    WHERE OrderId = 149999 AND IsOpen = 1 OPTION (RECOMPILE);';
DECLARE @Aggregate nvarchar(max) = N'
    SELECT ProductId, SUM(Quantity * UnitPrice) AS Revenue
    FROM sales.OrderLineBenchmark
    GROUP BY ProductId OPTION (RECOMPILE);';

PRINT 'Clustered PK baseline, no secondary index';
SET STATISTICS IO, TIME ON;
EXEC sys.sp_executesql @Point;
EXEC sys.sp_executesql @Aggregate;
EXEC sys.sp_executesql @Point;
EXEC sys.sp_executesql @Aggregate;
SET STATISTICS IO, TIME OFF;


-- Task 3 - Create a covering rowstore index
CREATE INDEX IX_OrderLineBenchmark_Order
    ON sales.OrderLineBenchmark (OrderId, IsOpen) INCLUDE (ProductId, Quantity, UnitPrice);
PRINT 'Covering rowstore';
SET STATISTICS IO, TIME ON;
EXEC sys.sp_executesql @Point;
EXEC sys.sp_executesql @Aggregate;
EXEC sys.sp_executesql @Point;
EXEC sys.sp_executesql @Aggregate;
SET STATISTICS IO, TIME OFF;
DROP INDEX IX_OrderLineBenchmark_Order ON sales.OrderLineBenchmark;


-- Task 4 - Create a filtered index
CREATE INDEX IX_OrderLineBenchmark_Open
    ON sales.OrderLineBenchmark (OrderId) INCLUDE (ProductId, Quantity, UnitPrice) WHERE IsOpen = 1;
PRINT 'Filtered rowstore';
SET STATISTICS IO, TIME ON;
EXEC sys.sp_executesql @Point;
EXEC sys.sp_executesql @Aggregate;
EXEC sys.sp_executesql @Point;
EXEC sys.sp_executesql @Aggregate;
SET STATISTICS IO, TIME OFF;
DROP INDEX IX_OrderLineBenchmark_Open ON sales.OrderLineBenchmark;


-- Task 5 - Create a columnstore index
CREATE NONCLUSTERED COLUMNSTORE INDEX IX_OrderLineBenchmark_Columnstore
    ON sales.OrderLineBenchmark (OrderId, ProductId, IsOpen, Quantity, UnitPrice);
PRINT 'Nonclustered columnstore';
SET STATISTICS IO, TIME ON;
EXEC sys.sp_executesql @Point;
EXEC sys.sp_executesql @Aggregate;
EXEC sys.sp_executesql @Point;
EXEC sys.sp_executesql @Aggregate;
SET STATISTICS IO, TIME OFF;


-- Task 6 - Compare configurations
/*
Record the second run for each pair. For columnstore, record LOB reads and segment statistics too.

SQL Server 2025 CU11 Docker sample, second execution. Timings rounded by STATISTICS TIME.
Configuration      | Point reads / ms  | Aggregate reads / ms
Clustered baseline | 4347 / 47         | 4405 / 30
Covering rowstore  | 3 / 0             | 4004 / 27
Filtered rowstore  | 2 / 0             | 4405 / 47
Columnstore        | 672 LOB / 0       | 341 LOB / 5

The filtered rowstore read the fewest pages for the targeted lookup. The columnstore
had the lowest aggregate elapsed time and used compressed column reads. Repeat on
your engine and use actual plans to confirm searches, scans and batch-mode operators.
*/
