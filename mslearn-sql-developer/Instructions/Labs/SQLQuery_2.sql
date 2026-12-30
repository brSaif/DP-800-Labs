USE AdventureWorksLT2025;
GO

-- select top(5) CustomerId, FirstName, LastName
-- from saleslt.Customer;

--  SELECT TOP (5) SalesOrderID, OrderDate, CustomerID 
--  FROM SalesLT.SalesOrderHeader;
    
--  SELECT TOP (5) ProductID, Name, ListPrice 
--  FROM SalesLT.Product;

--  CREATE OR ALTER VIEW SalesLT.vCustomerOrders AS 
--     SELECT c.CustomerID, CONCAT(c.FirstName, ' ', c.LastName) As CustomerName,
--     h.SalesOrderID,
--     h.OrderDate
--     FROM SalesLT.Customer c
--     INNER JOIN SalesLT.SalesOrderHeader h 
--     on c.CustomerID = h.CustomerID;

-- SELECT top (5) * FROM SalesLT.vCustomerOrders c
-- ORDER by c.OrderDate desc

-- CREATE OR ALTER PROCEDURE SalesLT.sp_AddOrderLineItem 
--     @SalesOrderId int,
--     @ProductId int,
--     @Quantity INT
-- AS 
-- BEGIN
--     SET NOCOUNT ON;

--     BEGIN TRANSACTION;

--     DECLARE @UnitPrice DECIMAL(18,2);
--     SELECT @UnitPrice = CAST(ListPrice as decimal(18,2))
--     FROM Product
--     WHERE ProductID = @ProductId;

--     IF @UnitPrice IS NULL
--     BEGIN
--         ROLLBACK TRANSACTION;
--         THROW 50010, 'Invalid ProductId supplied.', 1;
--     END

--     IF NOT EXISTS (SELECT 1 FROM SalesLT.SalesOrderHeader WHERE SalesOrderID = @SalesOrderId)
--     BEGIN
--         ROLLBACK TRANSACTION;
--         THROW 50011, 'Invalid SalesOrderId Specified .', 1;
--     END

--     INSERT INTO SalesLT.SalesOrderDetail (SalesOrderID, OrderQty, ProductID, UnitPrice, UnitPriceDiscount)
--  	VALUES (@SalesOrderID, @Quantity, @ProductID, @UnitPrice, 0);
    
--     UPDATE h 
--     SET SubTotal = d.SumLineTotal, ModifiedDate = SYSUTCDATETIME()
--     FROM SalesLT.SalesOrderHeader h
--     INNER JOIN (
--         SELECT SalesOrderId, SUM(LineTotal) AS SumLineTotal
--         FROM SalesLT.SalesOrderDetail 
--         where SalesOrderDetailID = @SalesOrderId
--         GROUP BY SalesOrderID
--     ) d 
--     ON h.SalesOrderID = d.SalesOrderID

--     COMMIT TRANSACTION;
-- END;


-- DECLARE @SalesOrderID INT = (SELECT TOP 1 SalesOrderID 
--                              FROM SalesLT.SalesOrderHeader 
--                              ORDER BY SalesOrderID DESC);
 

-- --  exec SalesLT.sp_AddOrderLineItem @SalesOrderId = @SalesOrderId,
-- --                             @ProductId = 680,
-- --                             @Quantity = 1;

-- SELECT  * 
--  FROM SalesLT.SalesOrderDetail 
--  WHERE SalesOrderID = @SalesOrderID 
--  ORDER BY SalesOrderDetailID DESC;

--   SELECT SalesOrderID, SubTotal, TaxAmt, Freight, TotalDue 
--  FROM SalesLT.SalesOrderHeader 
--  WHERE SalesOrderID = @SalesOrderID;

-- CREATE OR ALTER FUNCTION SalesLT.fnOrderTotal (@OrderId int) 
--     RETURNS DECIMAL(18,2)
--     AS
--     BEGIN
--         DECLARE @Total DECIMAL(18,2);
--         SELECT @Total = SUM (LineTotal)
--         FROM SalesLT.SalesOrderDetail
--         WHERE SalesOrderID = @OrderId;

--         RETURN ISNULL(@Total, 0.00);
--     END;

-- GO


--  SELECT d.SalesOrderID, SalesLT.fnOrderTotal(d.SalesOrderID) AS OrderTotal
--  FROM SalesLT.SalesOrderDetail d
--  GROUP BY d.SalesOrderID
--  ORDER BY d.SalesOrderID DESC;

--  GO

--  CREATE OR ALTER FUNCTION SalesLT.fnGetCustomerOrders(@CustomerId int)
--     RETURNS TABLE
--     AS RETURN (SELECT h.SalesOrderID, h.OrderDate
--         FROM SalesLT.SalesOrderHeader h 
--         WHERE CustomerID = @CustomerId
--     );
-- GO

-- SELECT *
-- FROM SalesLT.fnGetCustomerOrders(29929)
-- ORDER BY OrderDate

-- SELECT CONCAT(c.FirstName, ' ', c.LastName) AS CustomerName, o.SalesOrderID, o.OrderDate
-- FROM SalesLT.Customer c 
--     CROSS APPLY SalesLT.fnGetCustomerOrders(c.CustomerID) o
-- WHERE   c.CustomerID = 29929


-- 
/*
    CREATE TRIGGERS SECTION
*/

IF OBJECT_ID('SalesLT.OrderAudit') IS NULL
BEGIN
    CREATE TABLE SalesLT.OrderAudit (
      AuditID     INT IDENTITY(1,1) PRIMARY KEY,
         OrderID     INT NOT NULL,
         OldTotal    DECIMAL(18,2) NULL,
         NewTotal    DECIMAL(18,2) NULL,
         ChangedAt   DATETIME2 NOT NULL DEFAULT SYSUTCDATETIME()  
    )
END;
GO


 -- Trigger on order details updates
 CREATE OR ALTER TRIGGER SalesLT.trg_LogOrderTotalChange
 ON SalesLT.SalesOrderDetail
 AFTER INSERT, UPDATE
 AS
 BEGIN
     SET NOCOUNT ON;

     ;WITH AffectedOrders AS (
         SELECT SalesOrderID FROM inserted
         UNION
         SELECT SalesOrderID FROM deleted
     ),
     -- New totals from the base table (already reflects changes)
     NewTotals AS (
         SELECT d.SalesOrderID, SUM(d.OrderQty * d.UnitPrice) AS Total
         FROM SalesLT.SalesOrderDetail d
         INNER JOIN AffectedOrders a ON d.SalesOrderID = a.SalesOrderID
         GROUP BY d.SalesOrderID
     ),
     -- Contribution of the newly inserted/updated rows
     InsertedTotals AS (
         SELECT SalesOrderID, SUM(OrderQty * UnitPrice) AS Total
         FROM inserted
         GROUP BY SalesOrderID
     ),
     -- Contribution of the previous row versions (empty on INSERT)
     DeletedTotals AS (
         SELECT SalesOrderID, SUM(OrderQty * UnitPrice) AS Total
         FROM deleted
         GROUP BY SalesOrderID
     )
     INSERT INTO SalesLT.OrderAudit (OrderID, OldTotal, NewTotal)
     SELECT
         n.SalesOrderID,
         n.Total - ISNULL(i.Total, 0) + ISNULL(d.Total, 0) AS OldTotal,
         n.Total AS NewTotal
     FROM NewTotals n
     LEFT JOIN InsertedTotals i ON n.SalesOrderID = i.SalesOrderID
     LEFT JOIN DeletedTotals d ON n.SalesOrderID = d.SalesOrderID;
 END;

  -- Update an order detail to change the total
 UPDATE d
 SET OrderQty = OrderQty + 1
 FROM SalesLT.SalesOrderDetail d
 WHERE d.SalesOrderID = (SELECT TOP 1 SalesOrderID FROM SalesLT.SalesOrderHeader ORDER BY SalesOrderID DESC);
    
 SELECT TOP (5) * 
 FROM SalesLT.OrderAudit
 ORDER BY AuditID DESC;

--  USE master;
--  GO

--  Drop DATABASE AdventureWorksLT2025;
--  GO