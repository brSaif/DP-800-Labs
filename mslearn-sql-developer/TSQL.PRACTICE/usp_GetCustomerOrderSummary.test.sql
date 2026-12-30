-- Run after creating SalesLT.usp_GetCustomerOrderSummary in AdventureWorksLT.
SET NOCOUNT ON;

DECLARE @Actual TABLE
(
    CustomerName NVARCHAR(101),
    TotalOrders INT,
    TotalOrderAmount DECIMAL(38, 6),
    LastOrderDate DATETIME
);

DECLARE @CustomerID INT;

-- Choose a customer with a multi-line order to detect inflated order counts.
SELECT TOP (1) @CustomerID = h.CustomerID
FROM SalesLT.SalesOrderHeader AS h
INNER JOIN SalesLT.SalesOrderDetail AS d
    ON d.SalesOrderID = h.SalesOrderID
GROUP BY h.SalesOrderID, h.CustomerID
HAVING COUNT(*) > 1
ORDER BY h.SalesOrderID;

IF @CustomerID IS NULL
    THROW 51000, 'Test requires a customer with a multi-line order.', 1;

INSERT INTO @Actual (CustomerName, TotalOrders, TotalOrderAmount, LastOrderDate)
EXEC SalesLT.usp_GetCustomerOrderSummary @CustomerID = @CustomerID;

IF (SELECT COUNT(*) FROM @Actual) <> 1 OR EXISTS
(
    SELECT CustomerName, TotalOrders, TotalOrderAmount, LastOrderDate
    FROM @Actual
    EXCEPT
    SELECT
        CONCAT(c.FirstName, N' ', c.LastName),
        (SELECT COUNT(*) FROM SalesLT.SalesOrderHeader AS h WHERE h.CustomerID = c.CustomerID),
        (SELECT SUM(d.LineTotal)
         FROM SalesLT.SalesOrderDetail AS d
         INNER JOIN SalesLT.SalesOrderHeader AS h ON h.SalesOrderID = d.SalesOrderID
         WHERE h.CustomerID = c.CustomerID),
        (SELECT MAX(h.OrderDate) FROM SalesLT.SalesOrderHeader AS h WHERE h.CustomerID = c.CustomerID)
    FROM SalesLT.Customer AS c
    WHERE c.CustomerID = @CustomerID
)
    THROW 51001, 'The customer order summary does not match the source data.', 1;

DELETE FROM @Actual;

INSERT INTO @Actual (CustomerName, TotalOrders, TotalOrderAmount, LastOrderDate)
EXEC SalesLT.usp_GetCustomerOrderSummary;

IF (SELECT COUNT(*) FROM @Actual) <> (SELECT COUNT(*) FROM SalesLT.Customer)
    THROW 51002, 'Omitting CustomerID must return one row per customer.', 1;

IF (SELECT COUNT(*) FROM @Actual WHERE TotalOrders = 0 AND TotalOrderAmount = 0 AND LastOrderDate IS NULL) <>
   (SELECT COUNT(*) FROM SalesLT.Customer AS c WHERE NOT EXISTS
       (SELECT 1 FROM SalesLT.SalesOrderHeader AS h WHERE h.CustomerID = c.CustomerID))
    THROW 51003, 'Customers without orders must have zero totals and a NULL date.', 1;

DELETE FROM @Actual;

INSERT INTO @Actual (CustomerName, TotalOrders, TotalOrderAmount, LastOrderDate)
EXEC SalesLT.usp_GetCustomerOrderSummary @CustomerID = NULL;

IF (SELECT COUNT(*) FROM @Actual) <> (SELECT COUNT(*) FROM SalesLT.Customer)
    THROW 51004, 'Passing NULL must return one row per customer.', 1;

DELETE FROM @Actual;

INSERT INTO @Actual (CustomerName, TotalOrders, TotalOrderAmount, LastOrderDate)
EXEC SalesLT.usp_GetCustomerOrderSummary @CustomerID = -1;

IF EXISTS (SELECT 1 FROM @Actual)
    THROW 51005, 'An unknown customer ID must return no rows.', 1;

PRINT 'All customer order summary tests passed.';
