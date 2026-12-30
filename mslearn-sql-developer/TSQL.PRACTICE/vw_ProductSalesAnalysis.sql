/*
    View: SalesLT.vw_ProductSalesAnalysis
    Purpose: Summarize product sales using discounted line totals before tax and freight.
    Author: Codex
*/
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
