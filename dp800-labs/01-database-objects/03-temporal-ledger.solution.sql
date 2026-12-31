-- Table of contents
-- Initial Setup
-- Task 1 - Enable product history
-- Task 2 - Produce price history reports
-- Task 3 - Create payment ledgers
-- Task 4 - Verify ledger integrity

-- Initial Setup
-- M1-03 solution. Run once after 01-schema-constraints.solution.sql.
USE Dp800Lab;
GO


-- Task 1 - Enable product history
ALTER TABLE sales.Product ADD
    ValidFrom datetime2(7) GENERATED ALWAYS AS ROW START HIDDEN NOT NULL
        CONSTRAINT DF_Product_ValidFrom DEFAULT SYSUTCDATETIME(),
    ValidTo datetime2(7) GENERATED ALWAYS AS ROW END HIDDEN NOT NULL
        CONSTRAINT DF_Product_ValidTo DEFAULT CONVERT(datetime2(7), '9999-12-31 23:59:59.9999999'),
    PERIOD FOR SYSTEM_TIME (ValidFrom, ValidTo);
ALTER TABLE sales.Product SET
    (SYSTEM_VERSIONING = ON
        (HISTORY_TABLE = sales.ProductHistory, HISTORY_RETENTION_PERIOD = 12 MONTHS));
GO


-- Task 2 - Produce price history reports
-- Run in autocommit so each UPDATE gets a different transaction start time.
DECLARE @Before datetime2(7) = SYSUTCDATETIME();
WAITFOR DELAY '00:00:00.100';
UPDATE sales.Product SET ListPrice = 14.00 WHERE Sku = 'BELL-01';
WAITFOR DELAY '00:00:00.100';
UPDATE sales.Product SET ListPrice = 14.50 WHERE Sku = 'BELL-01';
DECLARE @After datetime2(7) = SYSUTCDATETIME();

SELECT Sku, ListPrice FROM sales.Product FOR SYSTEM_TIME AS OF @Before WHERE Sku = 'BELL-01';
SELECT Sku, ListPrice, ValidFrom, ValidTo
FROM sales.Product FOR SYSTEM_TIME BETWEEN @Before AND @After
WHERE Sku = 'BELL-01' ORDER BY ValidFrom;
SELECT Sku, ListPrice, ValidFrom, ValidTo
FROM sales.Product FOR SYSTEM_TIME ALL WHERE Sku = 'BELL-01' ORDER BY ValidFrom;

-- Temporal timestamps are UTC. Yesterday can precede the first captured version.
DECLARE @Yesterday10Utc datetime2(7) =
    DATEADD(hour, 10, CONVERT(datetime2(7), CONVERT(date, DATEADD(day, -1, SYSUTCDATETIME()))));
SELECT Sku, ListPrice FROM sales.Product FOR SYSTEM_TIME AS OF @Yesterday10Utc WHERE Sku = 'BELL-01';
GO


-- Task 3 - Create payment ledgers
CREATE TABLE sales.PaymentAudit
(
    PaymentId int NOT NULL CONSTRAINT PK_PaymentAudit PRIMARY KEY,
    Amount decimal(19,4) NOT NULL
) WITH (LEDGER = ON (APPEND_ONLY = ON));

CREATE TABLE sales.PaymentBalance
(
    PaymentId int NOT NULL CONSTRAINT PK_PaymentBalance PRIMARY KEY,
    Amount decimal(19,4) NOT NULL
)
WITH (SYSTEM_VERSIONING = ON (HISTORY_TABLE = sales.PaymentBalanceHistory),
      LEDGER = ON (LEDGER_VIEW = sales.PaymentBalanceLedger));

INSERT sales.PaymentAudit (PaymentId, Amount) VALUES (1, 25);
INSERT sales.PaymentBalance (PaymentId, Amount) VALUES (1, 25);
UPDATE sales.PaymentBalance SET Amount = 30 WHERE PaymentId = 1;
GO


-- Task 4 - Verify ledger integrity
ALTER DATABASE Dp800Lab SET ALLOW_SNAPSHOT_ISOLATION ON;
GO

-- Execute this UPDATE separately to observe the append-only rejection.
-- UPDATE sales.PaymentAudit SET Amount = 99 WHERE PaymentId = 1;

DECLARE @Digest TABLE (Digest nvarchar(max));
INSERT @Digest EXEC sys.sp_generate_database_ledger_digest;
DECLARE @TrustedDigests nvarchar(max) = (SELECT CONCAT(N'[', Digest, N']') FROM @Digest);
SELECT @TrustedDigests AS DigestToStoreExternally;
EXEC sys.sp_verify_database_ledger @digests = @TrustedDigests;

-- The call above exercises verification. For evidence over time, save the digest
-- in independently controlled immutable storage and verify later from that copy.
