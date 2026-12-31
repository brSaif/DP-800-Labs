-- Table of contents
-- Initial Setup
-- Task 1 - Create order payloads
-- Task 2 - Index customer lookup
-- Task 3 - Expand order items
-- Task 4 - Update status
-- Task 5 - Return nested customer reports

-- Initial Setup
-- M1-06 solution. SQL Server 2025 or Azure SQL with native json and JSON_CONTAINS.
USE Dp800Lab;
GO
SET ANSI_NULLS, ANSI_PADDING, ANSI_WARNINGS, ARITHABORT, CONCAT_NULL_YIELDS_NULL, QUOTED_IDENTIFIER ON;
SET NUMERIC_ROUNDABORT OFF;
GO
IF SCHEMA_ID(N'sales') IS NULL EXEC(N'CREATE SCHEMA sales AUTHORIZATION dbo;');
GO

-- Task 1 - Create order payloads
CREATE TABLE sales.OrderPayload
(
    PayloadId int NOT NULL CONSTRAINT PK_OrderPayload PRIMARY KEY,
    Payload json NOT NULL,
    CustomerId AS CONVERT(int, JSON_VALUE(Payload, '$.customerId'))
);

INSERT sales.OrderPayload (PayloadId, Payload)
SELECT value, JSON_OBJECT(
    'customerId': 1000 + value % 12,
    'orderId': 5000 + value,
    'status': 'new',
    'items': JSON_ARRAY(
        JSON_OBJECT('sku': 'BELL-01', 'qty': 1 + value % 3),
        JSON_OBJECT('sku': 'BAG-01', 'qty': 1)))
FROM GENERATE_SERIES(1, 50);


-- Task 2 - Index customer lookup
CREATE INDEX IX_OrderPayload_Customer ON sales.OrderPayload (CustomerId);
-- The computed column gives the path a strongly typed index key. FORCESEEK visibly
-- demonstrates access on the small fixture, where the optimizer might prefer a scan.
SELECT PayloadId, CustomerId
FROM sales.OrderPayload WITH (INDEX(IX_OrderPayload_Customer), FORCESEEK)
WHERE CustomerId = 1003;


-- Task 3 - Expand order items
-- Cast to nvarchar(max) for OPENJSON on targets with the native-json input limitation.
SELECT p.PayloadId, i.Sku, i.Quantity
FROM sales.OrderPayload AS p
CROSS APPLY OPENJSON(CONVERT(nvarchar(max), p.Payload), '$.items')
WITH (Sku varchar(24) '$.sku', Quantity int '$.qty') AS i
ORDER BY p.PayloadId, i.Sku;


-- Task 4 - Update status
UPDATE sales.OrderPayload
SET Payload = JSON_MODIFY(CONVERT(nvarchar(max), Payload), '$.status', 'shipped')
WHERE PayloadId = 1;


-- Task 5 - Return nested customer reports
-- JSON_VALUE extracts a scalar. JSON_QUERY extracts an object or array and marks it
-- as JSON so the containing constructor can embed it.
SELECT CustomerId,
       JSON_OBJECT('customerId': CustomerId,
                   'orders': JSON_ARRAYAGG(
                       JSON_OBJECT('id': CONVERT(int, JSON_VALUE(Payload, '$.orderId')),
                                   'status': JSON_VALUE(Payload, '$.status'),
                                   'items': JSON_QUERY(Payload, '$.items'))
                       ORDER BY PayloadId)) AS CustomerResponse
FROM sales.OrderPayload
WHERE JSON_CONTAINS(Payload, 'BELL-01', '$.items[*].sku') = 1
GROUP BY CustomerId ORDER BY CustomerId;
