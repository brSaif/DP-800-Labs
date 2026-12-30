USE AdventureWorksLT2025;
GO

CREATE OR ALTER PROCEDURE SalesLT.usp_GetCustomerOrderSummary
    @CustomerID INT = NULL
AS
BEGIN
    SET NOCOUNT ON;

    BEGIN TRY
        -- Aggregate detail rows per order before counting orders per customer.
        ;WITH OrderAmounts AS
        (
            SELECT
                h.SalesOrderID,
                h.CustomerID,
                h.OrderDate,
                SUM(COALESCE(d.LineTotal, 0)) AS OrderAmount
            FROM SalesLT.SalesOrderHeader AS h
            LEFT JOIN SalesLT.SalesOrderDetail AS d
                ON d.SalesOrderID = h.SalesOrderID
            WHERE @CustomerID IS NULL OR h.CustomerID = @CustomerID
            GROUP BY h.SalesOrderID, h.CustomerID, h.OrderDate
        ),
        CustomerOrders AS
        (
            SELECT
                CustomerID,
                COUNT(*) AS TotalOrders,
                SUM(OrderAmount) AS TotalOrderAmount,
                MAX(OrderDate) AS LastOrderDate
            FROM OrderAmounts
            GROUP BY CustomerID
        )
        SELECT
            CONCAT(c.FirstName, N' ', c.LastName) AS CustomerName,
            COALESCE(o.TotalOrders, 0) AS TotalOrders,
            COALESCE(o.TotalOrderAmount, 0) AS TotalOrderAmount,
            o.LastOrderDate
        FROM SalesLT.Customer AS c
        LEFT JOIN CustomerOrders AS o
            ON o.CustomerID = c.CustomerID
        WHERE @CustomerID IS NULL OR c.CustomerID = @CustomerID
        ORDER BY c.CustomerID;
    END TRY
    BEGIN CATCH
        THROW;
    END CATCH;
END;
GO

EXEC SalesLT.usp_GetCustomerOrderSummary @CustomerID = 1;
GO

CREATE OR ALTER VIEW SalesLT.vw_ProductSalesAnalysis
AS
WITH ProductSales AS
(
    SELECT
        d.ProductID,
        SUM(CONVERT(BIGINT, d.OrderQty)) AS TotalQuantitySold,
        SUM(d.LineTotal) AS TotalRevenue,
        COUNT(DISTINCT d.SalesOrderID) AS OrderCount
    FROM SalesLT.SalesOrderDetail AS d
    GROUP BY d.ProductID
)
SELECT
    p.Name AS ProductName,
    pc.Name AS CategoryName,
    COALESCE(s.TotalQuantitySold, 0) AS TotalQuantitySold,
    COALESCE(s.TotalRevenue, 0) AS TotalRevenue,
    -- Divide revenue by units sold to weight the average by quantity.
    s.TotalRevenue / NULLIF(s.TotalQuantitySold, 0) AS AverageSalePrice,
    COALESCE(s.OrderCount, 0) AS OrderCount
FROM SalesLT.Product AS p
LEFT JOIN SalesLT.ProductCategory AS pc
    ON pc.ProductCategoryID = p.ProductCategoryID
LEFT JOIN ProductSales AS s
    ON s.ProductID = p.ProductID;
GO

SELECT *
FROM SalesLT.vw_ProductSalesAnalysis


 SELECT *
 FROM SalesLT.SalesOrderHeader h, SalesLT.SalesOrderDetail d, SalesLT.Product p
 WHERE h.SalesOrderID = d.SalesOrderID
 AND d.ProductID = p.ProductID
 AND h.OrderDate > '2008-01-01'


SELECT
    h.SalesOrderID,
    h.OrderDate,
    d.SalesOrderDetailID,
    d.ProductID,
    p.Name AS ProductName,
    d.OrderQty,
    d.UnitPrice,
    d.LineTotal
FROM SalesLT.SalesOrderHeader AS h
INNER JOIN SalesLT.SalesOrderDetail AS d
    ON d.SalesOrderID = h.SalesOrderID
INNER JOIN SalesLT.Product AS p
    ON p.ProductID = d.ProductID
WHERE h.OrderDate > '20080101';