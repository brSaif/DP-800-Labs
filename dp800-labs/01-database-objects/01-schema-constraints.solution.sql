-- Table of contents
-- Initial Setup
-- Task 1 - Create the sales schema objects
-- Task 2 - Seed and inspect generated values
-- Task 3 - Verify constraints and cascade

-- Initial Setup
-- M1-01 solution. Run once in the disposable Dp800Lab database.
USE Dp800Lab;
GO
-- Task 1 - Create the sales schema objects
IF SCHEMA_ID(N'sales') IS NULL EXEC(N'CREATE SCHEMA sales AUTHORIZATION dbo;');
GO
-- Integer surrogate keys are compact. Names use Unicode for international data.
-- The email column stores ASCII addresses for this lab. decimal(19,4) gives exact
-- monetary arithmetic with four decimal places. datetime2(0) stores whole UTC seconds.
CREATE SEQUENCE sales.DocumentNumber AS bigint START WITH 10000 INCREMENT BY 1;

CREATE TABLE sales.Customer
(
    CustomerId int IDENTITY CONSTRAINT PK_Customer PRIMARY KEY,
    CustomerName nvarchar(100) NOT NULL,
    Email varchar(254) NOT NULL CONSTRAINT UQ_Customer_Email UNIQUE
);

CREATE TABLE sales.Product
(
    ProductId int IDENTITY CONSTRAINT PK_Product PRIMARY KEY,
    Sku varchar(24) NOT NULL CONSTRAINT UQ_Product_Sku UNIQUE,
    Name nvarchar(100) NOT NULL,
    ListPrice decimal(19,4) NOT NULL CONSTRAINT CK_Product_ListPrice CHECK (ListPrice >= 0)
);

-- A document number uses bigint so both document types can share a large sequence.
CREATE TABLE sales.[Order]
(
    OrderId int IDENTITY CONSTRAINT PK_Order PRIMARY KEY,
    CustomerId int NOT NULL CONSTRAINT FK_Order_Customer REFERENCES sales.Customer(CustomerId),
    DocumentNumber bigint NOT NULL CONSTRAINT DF_Order_Number DEFAULT (NEXT VALUE FOR sales.DocumentNumber)
        CONSTRAINT UQ_Order_Number UNIQUE,
    OrderedAt datetime2(0) NOT NULL CONSTRAINT DF_Order_OrderedAt DEFAULT SYSUTCDATETIME()
);

-- Order lines belong to their order. Product and customer references protect existing sales.
CREATE TABLE sales.OrderLine
(
    OrderId int NOT NULL CONSTRAINT FK_OrderLine_Order REFERENCES sales.[Order](OrderId) ON DELETE CASCADE,
    LineNumber smallint NOT NULL,
    ProductId int NOT NULL CONSTRAINT FK_OrderLine_Product REFERENCES sales.Product(ProductId),
    Quantity int NOT NULL CONSTRAINT CK_OrderLine_Quantity CHECK (Quantity > 0),
    UnitPrice decimal(19,4) NOT NULL CONSTRAINT CK_OrderLine_UnitPrice CHECK (UnitPrice >= 0),
    CONSTRAINT PK_OrderLine PRIMARY KEY (OrderId, LineNumber)
);

CREATE TABLE sales.Invoice
(
    InvoiceId int IDENTITY CONSTRAINT PK_Invoice PRIMARY KEY,
    OrderId int NOT NULL CONSTRAINT FK_Invoice_Order REFERENCES sales.[Order](OrderId),
    DocumentNumber bigint NOT NULL CONSTRAINT DF_Invoice_Number DEFAULT (NEXT VALUE FOR sales.DocumentNumber)
        CONSTRAINT UQ_Invoice_Number UNIQUE
);
GO


-- Task 2 - Seed and inspect generated values
INSERT sales.Customer (CustomerName, Email) VALUES (N'Zoë Tran', 'zoe@example.test');
INSERT sales.Product (Sku, Name, ListPrice)
VALUES ('BELL-01', N'Touring bell', 12.50), ('BAG-01', N'Saddle bag', 24.95);
INSERT sales.[Order] (CustomerId)
OUTPUT inserted.OrderId, inserted.DocumentNumber, inserted.OrderedAt
VALUES (1);
INSERT sales.OrderLine (OrderId, LineNumber, ProductId, Quantity, UnitPrice)
VALUES (1, 1, 1, 2, 12.50);
INSERT sales.Invoice (OrderId)
OUTPUT inserted.InvoiceId, inserted.DocumentNumber
VALUES (1);

-- A sequence can allocate a value before an INSERT. An IDENTITY is assigned by its table.
-- Both generators can have gaps. The defaults do not guarantee uniqueness across manually supplied numbers.
SELECT NEXT VALUE FOR sales.DocumentNumber AS AllocatedBeforeInsert;


-- Task 3 - Verify constraints and cascade
-- Run these failing statements individually after the seed.
-- PK: INSERT sales.OrderLine VALUES (1, 1, 1, 1, 12.50);
-- UNIQUE: INSERT sales.Customer (CustomerName, Email) VALUES (N'Duplicate', 'zoe@example.test');
-- CHECK: INSERT sales.OrderLine VALUES (1, 2, 1, 0, 12.50);
-- FK with cascade: INSERT sales.OrderLine VALUES (-1, 1, 1, 1, 12.50);
-- FK without cascade: INSERT sales.[Order] (CustomerId) VALUES (-1);
-- DEFAULT supplies omitted values. Explicit NULL bypasses it and fails the NOT NULL constraint.
-- INSERT sales.[Order] (CustomerId, OrderedAt) VALUES (1, NULL);

BEGIN TRANSACTION;
INSERT sales.[Order] (CustomerId) VALUES (1);
DECLARE @OrderId int = CONVERT(int, SCOPE_IDENTITY());
INSERT sales.OrderLine VALUES (@OrderId, 1, 1, 1, 12.50);
DELETE sales.[Order] WHERE OrderId = @OrderId;
SELECT COUNT(*) AS RemainingLines FROM sales.OrderLine WHERE OrderId = @OrderId; -- 0
ROLLBACK;
