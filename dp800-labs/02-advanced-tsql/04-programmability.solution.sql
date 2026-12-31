-- Table of contents
-- Initial Setup
-- Task 1 - Create an indexed sales view
-- Task 2 - Create a scalar line-total function
-- Task 3 - Compare table-valued functions
-- Task 4 - Implement order placement
-- Task 5 - Implement and verify audit triggers
-- Task 6 - Prove atomic rollback

-- Initial Setup
-- M2-04 solution. Run after M1-01. Enable actual plans for the TVF comparison.
USE Dp800Lab;
GO
SET ANSI_NULLS, ANSI_PADDING, ANSI_WARNINGS, ARITHABORT, CONCAT_NULL_YIELDS_NULL, QUOTED_IDENTIFIER ON;
SET NUMERIC_ROUNDABORT OFF;
GO

-- Task 1 - Create an indexed sales view
-- The indexed view uses two-part names, shared ownership and deterministic expressions.
-- Grouped indexed views need COUNT_BIG(*). Create the unique clustered index first.
CREATE OR ALTER VIEW sales.vProductSales WITH SCHEMABINDING AS
SELECT ProductId, COUNT_BIG(*) AS LineCount, SUM(Quantity * UnitPrice) AS Revenue
FROM sales.OrderLine GROUP BY ProductId;
GO
CREATE UNIQUE CLUSTERED INDEX CIX_ProductSales ON sales.vProductSales(ProductId);
GO

-- Task 2 - Create a scalar line-total function
CREATE OR ALTER FUNCTION sales.LineTotal(@Quantity int, @UnitPrice decimal(19,4))
RETURNS decimal(30,4) WITH SCHEMABINDING AS
BEGIN
    RETURN @Quantity * @UnitPrice;
END;
GO
SELECT is_inlineable FROM sys.sql_modules WHERE object_id = OBJECT_ID(N'sales.LineTotal');
SELECT OrderId, LineNumber, sales.LineTotal(Quantity, UnitPrice) AS LineTotal FROM sales.OrderLine;
GO

-- Task 3 - Compare table-valued functions
CREATE OR ALTER FUNCTION sales.OrderLinesInline(@OrderId int)
RETURNS TABLE AS RETURN
(
    SELECT LineNumber, ProductId, Quantity * UnitPrice AS LineTotal
    FROM sales.OrderLine WHERE OrderId = @OrderId
);
GO
CREATE OR ALTER FUNCTION sales.OrderLinesMulti(@OrderId int)
RETURNS @Lines TABLE (LineNumber smallint, ProductId int, LineTotal decimal(30,4)) AS
BEGIN
    INSERT @Lines (LineNumber, ProductId, LineTotal)
    SELECT LineNumber, ProductId, Quantity * UnitPrice FROM sales.OrderLine WHERE OrderId = @OrderId;
    RETURN;
END;
GO
SELECT LineNumber, ProductId, LineTotal FROM sales.OrderLinesInline(1);
SELECT LineNumber, ProductId, LineTotal FROM sales.OrderLinesMulti(1);
-- The inline TVF exposes its seek and estimate to the caller. The multi-statement
-- TVF materializes rows. A qualified plan may use interleaved execution to improve its estimate.
GO

-- Task 4 - Implement order placement
CREATE OR ALTER PROCEDURE sales.usp_PlaceOrder
    @CustomerId int, @ProductId int, @Quantity int, @OrderId int OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    SET @OrderId = NULL;
    DECLARE @OwnTransaction bit = IIF(@@TRANCOUNT = 0, 1, 0);
    BEGIN TRY
        IF @OwnTransaction = 1 BEGIN TRANSACTION;
        ELSE SAVE TRANSACTION PlaceOrder;

        IF @Quantity IS NULL OR @Quantity < 1 THROW 50001, 'Quantity must be positive.', 1;

        INSERT sales.[Order] (CustomerId) VALUES (@CustomerId);
        DECLARE @NewOrderId int = CONVERT(int, SCOPE_IDENTITY());
        DECLARE @Price decimal(19,4);
        SELECT @Price = ListPrice FROM sales.Product WHERE ProductId = @ProductId;
        IF @Price IS NULL THROW 50001, 'Unknown product.', 2;

        INSERT sales.OrderLine (OrderId, LineNumber, ProductId, Quantity, UnitPrice)
        VALUES (@NewOrderId, 1, @ProductId, @Quantity, @Price);

        IF @OwnTransaction = 1 COMMIT TRANSACTION;
        SET @OrderId = @NewOrderId;
    END TRY
    BEGIN CATCH
        IF @OwnTransaction = 1 AND XACT_STATE() <> 0 ROLLBACK TRANSACTION;
        ELSE IF @OwnTransaction = 0 AND XACT_STATE() = 1 ROLLBACK TRANSACTION PlaceOrder;
        -- A doomed caller-owned transaction must be rolled back by its owner.
        THROW;
    END CATCH;
END;
GO

-- Task 5 - Implement and verify audit triggers
CREATE TABLE sales.OrderAudit
(
    AuditId bigint IDENTITY PRIMARY KEY,
    OrderId int NOT NULL,
    ActionName varchar(6) NOT NULL,
    OldCustomerId int NULL,
    NewCustomerId int NOT NULL,
    ChangedAt datetime2(7) NOT NULL DEFAULT SYSUTCDATETIME()
);
GO
CREATE OR ALTER TRIGGER sales.tr_OrderAudit ON sales.[Order]
AFTER INSERT, UPDATE AS
BEGIN
    SET NOCOUNT ON;
    INSERT sales.OrderAudit (OrderId, ActionName, OldCustomerId, NewCustomerId)
    SELECT i.OrderId, IIF(d.OrderId IS NULL, 'INSERT', 'UPDATE'), d.CustomerId, i.CustomerId
    FROM inserted AS i LEFT JOIN deleted AS d ON d.OrderId = i.OrderId
    WHERE d.OrderId IS NULL
       OR EXISTS (SELECT i.CustomerId, i.DocumentNumber, i.OrderedAt
                  EXCEPT SELECT d.CustomerId, d.DocumentNumber, d.OrderedAt);
END;
GO
CREATE OR ALTER VIEW sales.vProductPrice AS SELECT ProductId, ListPrice FROM sales.Product;
GO
CREATE OR ALTER TRIGGER sales.tr_vProductPrice_Update ON sales.vProductPrice
INSTEAD OF UPDATE AS
BEGIN
    SET NOCOUNT ON;
    IF UPDATE(ProductId) THROW 50002, 'ProductId cannot be changed through this view.', 1;
    UPDATE p SET ListPrice = i.ListPrice
    FROM sales.Product AS p JOIN inserted AS i ON i.ProductId = p.ProductId
    WHERE p.ListPrice <> i.ListPrice;
END;
GO
BEGIN TRANSACTION;
UPDATE sales.vProductPrice SET ListPrice = 16.00 WHERE ProductId = 1;
SELECT ListPrice FROM sales.Product WHERE ProductId = 1;
ROLLBACK TRANSACTION;

DECLARE @OrderId int;
EXEC sales.usp_PlaceOrder @CustomerId = 1, @ProductId = 1, @Quantity = 2, @OrderId = @OrderId OUTPUT;
UPDATE sales.[Order] SET CustomerId = CustomerId WHERE OrderId = @OrderId;
SELECT OrderId, ActionName FROM sales.OrderAudit WHERE OrderId = @OrderId; -- One INSERT only.


-- Task 6 - Prove atomic rollback
DECLARE @Orders int = (SELECT COUNT(*) FROM sales.[Order]),
        @Lines int = (SELECT COUNT(*) FROM sales.OrderLine),
        @Audit int = (SELECT COUNT(*) FROM sales.OrderAudit);
-- Initialize the caller variable separately. An exception can abort OUTPUT copy-back.
SET @OrderId = NULL;
BEGIN TRY
    EXEC sales.usp_PlaceOrder @CustomerId = 1, @ProductId = -1, @Quantity = 2, @OrderId = @OrderId OUTPUT;
END TRY
BEGIN CATCH
    IF ERROR_NUMBER() <> 50001 OR ERROR_STATE() <> 2 THROW;
    SELECT ERROR_NUMBER() AS ExpectedError, ERROR_MESSAGE() AS ExpectedMessage;
END CATCH;
IF @OrderId IS NOT NULL OR @Orders <> (SELECT COUNT(*) FROM sales.[Order])
    OR @Lines <> (SELECT COUNT(*) FROM sales.OrderLine) OR @Audit <> (SELECT COUNT(*) FROM sales.OrderAudit)
    THROW 50003, 'Rollback verification failed.', 1;
SELECT @OrderId AS FailedOrderId, @Orders AS UnchangedOrders, @Lines AS UnchangedLines, @Audit AS UnchangedAudits;
