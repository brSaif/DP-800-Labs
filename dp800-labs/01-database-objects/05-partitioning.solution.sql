-- Table of contents
-- Initial Setup
-- Task 1 - Create monthly sales partitions
-- Task 2 - Report January sales
-- Task 3 - Archive January
-- Task 4 - Slide the partition window

-- Initial Setup
-- M1-05 solution. Run once in Dp800Lab. Enable actual plans to inspect the January seek.
USE Dp800Lab;
GO
IF SCHEMA_ID(N'sales') IS NULL EXEC(N'CREATE SCHEMA sales AUTHORIZATION dbo;');
GO

-- Task 1 - Create monthly sales partitions
-- Twelve monthly start boundaries, with January through November fully bounded.
CREATE PARTITION FUNCTION pfSalesMonth(date) AS RANGE RIGHT FOR VALUES
('20260101','20260201','20260301','20260401','20260501','20260601',
 '20260701','20260801','20260901','20261001','20261101','20261201');
CREATE PARTITION SCHEME psSalesMonth AS PARTITION pfSalesMonth ALL TO ([PRIMARY]);

CREATE TABLE sales.SalesHistory
(
    SaleDate date NOT NULL,
    SaleId int NOT NULL,
    Amount decimal(19,4) NOT NULL,
    CONSTRAINT PK_SalesHistory PRIMARY KEY CLUSTERED (SaleDate, SaleId)
) ON psSalesMonth(SaleDate);

INSERT sales.SalesHistory (SaleDate, SaleId, Amount)
SELECT DATEADD(month, m.value, DATEFROMPARTS(2026, 1, 15)), m.value * 100 + n.value, 25.00
FROM GENERATE_SERIES(0, 11) AS m CROSS JOIN GENERATE_SERIES(1, 3) AS n;


-- Task 2 - Report January sales
SELECT SaleDate, SaleId, Amount FROM sales.SalesHistory
WHERE SaleDate >= '20260101' AND SaleDate < '20260201'; -- Actual Partitions Accessed: 2.


-- Task 3 - Archive January
CREATE TABLE sales.SalesHistoryArchiveJan
(
    SaleDate date NOT NULL,
    SaleId int NOT NULL,
    Amount decimal(19,4) NOT NULL,
    CONSTRAINT PK_SalesHistoryArchiveJan PRIMARY KEY CLUSTERED (SaleDate, SaleId),
    CONSTRAINT CK_SalesHistoryArchiveJan CHECK (SaleDate >= '20260101' AND SaleDate < '20260201')
) ON [PRIMARY];

SELECT OBJECT_NAME(object_id) AS TableName, partition_number, rows
FROM sys.partitions
WHERE index_id = 1 AND object_id IN (OBJECT_ID(N'sales.SalesHistory'), OBJECT_ID(N'sales.SalesHistoryArchiveJan'))
ORDER BY TableName, partition_number;

ALTER TABLE sales.SalesHistory SWITCH PARTITION 2 TO sales.SalesHistoryArchiveJan;

SELECT OBJECT_NAME(object_id) AS TableName, partition_number, rows
FROM sys.partitions
WHERE index_id = 1 AND object_id IN (OBJECT_ID(N'sales.SalesHistory'), OBJECT_ID(N'sales.SalesHistoryArchiveJan'))
ORDER BY TableName, partition_number; -- Source P2 falls from 3 to 0. Archive rises from 0 to 3.


-- Task 4 - Slide the partition window
ALTER PARTITION FUNCTION pfSalesMonth() MERGE RANGE ('20260101');
-- December has rows, so adding a new boundary after them can require examining a
-- populated partition. In production, pre-split future boundaries before loading.
ALTER PARTITION SCHEME psSalesMonth NEXT USED [PRIMARY];
ALTER PARTITION FUNCTION pfSalesMonth() SPLIT RANGE ('20270101');
SELECT partition_number, rows
FROM sys.partitions WHERE object_id = OBJECT_ID(N'sales.SalesHistory') AND index_id = 1
ORDER BY partition_number; -- 33 live rows. The final partition starts empty.
