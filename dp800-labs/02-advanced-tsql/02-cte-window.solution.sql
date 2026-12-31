-- Table of contents
-- Initial Setup
-- Task 1 - Report employee management chains
-- Task 2 - Rank product revenue
-- Task 3 - Compare running-total frames
-- Task 4 - Report monthly revenue change
-- Task 5 - Find consecutive-day ordering streaks
-- Task 6 - Reuse a named window

-- Initial Setup
-- M2-02 solution.
USE AdventureWorks2022;
GO

-- Task 1 - Report employee management chains
WITH Org AS
(
    SELECT e.BusinessEntityID, e.OrganizationNode, 0 AS Depth,
           CONVERT(nvarchar(max), CONCAT(p.FirstName, N' ', p.LastName)) AS ManagementChain
    FROM HumanResources.Employee AS e JOIN Person.Person AS p ON p.BusinessEntityID = e.BusinessEntityID
    WHERE e.OrganizationNode = hierarchyid::GetRoot()
    UNION ALL
    SELECT e.BusinessEntityID, e.OrganizationNode, o.Depth + 1,
           CONCAT(o.ManagementChain, N' > ', p.FirstName, N' ', p.LastName)
    FROM Org AS o JOIN HumanResources.Employee AS e ON e.OrganizationNode.GetAncestor(1) = o.OrganizationNode
    JOIN Person.Person AS p ON p.BusinessEntityID = e.BusinessEntityID
)
SELECT BusinessEntityID, Depth, ManagementChain FROM Org ORDER BY OrganizationNode OPTION (MAXRECURSION 100);


-- Task 2 - Rank product revenue
WITH Revenue AS
(
    SELECT sc.ProductCategoryID, d.ProductID, SUM(d.LineTotal) AS Revenue
    FROM Sales.SalesOrderDetail AS d
    JOIN Production.Product AS p ON p.ProductID = d.ProductID
    JOIN Production.ProductSubcategory AS sc ON sc.ProductSubcategoryID = p.ProductSubcategoryID
    GROUP BY sc.ProductCategoryID, d.ProductID
), Ranked AS
(
    SELECT ProductCategoryID, ProductID, Revenue,
           ROW_NUMBER() OVER (PARTITION BY ProductCategoryID ORDER BY Revenue DESC, ProductID) AS RowNo,
           RANK() OVER (PARTITION BY ProductCategoryID ORDER BY Revenue DESC) AS RankNo,
           DENSE_RANK() OVER (PARTITION BY ProductCategoryID ORDER BY Revenue DESC) AS DenseRankNo
    FROM Revenue
)
SELECT ProductCategoryID, ProductID, Revenue, RowNo, RankNo, DenseRankNo
FROM Ranked WHERE RowNo <= 3 OR RankNo <= 3 OR DenseRankNo <= 3
ORDER BY ProductCategoryID, RowNo;

-- Controlled tie: RowNo = 1,2,3,4. RankNo = 1,2,2,4. DenseRankNo = 1,2,2,3.
SELECT d.ProductID, d.Revenue,
       ROW_NUMBER() OVER (ORDER BY d.Revenue DESC, d.ProductID) AS RowNo,
       RANK() OVER (ORDER BY d.Revenue DESC) AS RankNo,
       DENSE_RANK() OVER (ORDER BY d.Revenue DESC) AS DenseRankNo
FROM (VALUES (1,100),(2,90),(3,90),(4,80)) AS d(ProductID, Revenue)
ORDER BY RowNo;


-- Task 3 - Compare running-total frames
-- Pick a customer with same-day orders so the frame difference is visible.
DECLARE @CustomerId int = (
    SELECT TOP (1) h.CustomerID FROM Sales.SalesOrderHeader AS h
    GROUP BY h.CustomerID, CONVERT(date, h.OrderDate) HAVING COUNT(*) > 1
    ORDER BY h.CustomerID);
SELECT h.CustomerID, h.SalesOrderID, h.OrderDate, h.TotalDue,
       SUM(h.TotalDue) OVER (PARTITION BY h.CustomerID ORDER BY CONVERT(date, h.OrderDate), h.SalesOrderID
                             ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW) AS RunningRows,
       SUM(h.TotalDue) OVER (PARTITION BY h.CustomerID ORDER BY CONVERT(date, h.OrderDate)) AS RunningRange
FROM Sales.SalesOrderHeader AS h WHERE h.CustomerID = @CustomerId
ORDER BY h.OrderDate, h.SalesOrderID;

-- ROWS advances one ordered sale at a time. The default RANGE includes all peers
-- sharing the current date, so the first sale of a tied day already includes the next.
SELECT d.OrderId, d.OrderDay,
       SUM(d.Amount) OVER (ORDER BY d.OrderDay, d.OrderId ROWS UNBOUNDED PRECEDING) AS RunningRows,
       SUM(d.Amount) OVER (ORDER BY d.OrderDay) AS RunningRange
FROM (VALUES (1,CONVERT(date,'20260101'),10),(2,CONVERT(date,'20260101'),20),
             (3,CONVERT(date,'20260102'),5)) AS d(OrderId, OrderDay, Amount)
ORDER BY d.OrderId; -- ROWS: 10,30,35. RANGE: 30,30,35.


-- Task 4 - Report monthly revenue change
;WITH Monthly AS
(
    SELECT DATETRUNC(month, OrderDate) AS OrderMonth, SUM(TotalDue) AS Revenue
    FROM Sales.SalesOrderHeader GROUP BY DATETRUNC(month, OrderDate)
), Prior AS
(
    SELECT OrderMonth, Revenue, LAG(Revenue) OVER (ORDER BY OrderMonth) AS PriorRevenue,
           LAG(OrderMonth) OVER (ORDER BY OrderMonth) AS PriorMonth
    FROM Monthly
)
SELECT OrderMonth, Revenue,
       CASE WHEN DATEADD(month, 1, PriorMonth) = OrderMonth
            THEN CONVERT(decimal(12,2), 100.0 * (Revenue - PriorRevenue) / NULLIF(PriorRevenue, 0))
       END AS MonthOverMonthPct
FROM Prior ORDER BY OrderMonth;


-- Task 5 - Find consecutive-day ordering streaks
;WITH OrderDays AS
(
    SELECT DISTINCT CustomerID, CONVERT(date, OrderDate) AS OrderDay FROM Sales.SalesOrderHeader
), Islands AS
(
    SELECT CustomerID, OrderDay,
           DATEADD(day, -CONVERT(int, ROW_NUMBER() OVER (PARTITION BY CustomerID ORDER BY OrderDay)), OrderDay) AS Island
    FROM OrderDays
)
SELECT CustomerID, MIN(OrderDay) AS StartDay, MAX(OrderDay) AS EndDay, COUNT(*) AS Days
FROM Islands GROUP BY CustomerID, Island HAVING COUNT(*) >= 2
ORDER BY Days DESC, CustomerID, StartDay;


-- Task 6 - Reuse a named window
SELECT h.CustomerID, h.SalesOrderID, h.OrderDate,
       SUM(h.TotalDue) OVER (BySale ROWS UNBOUNDED PRECEDING) AS RunningRows,
       ROW_NUMBER() OVER BySale AS SaleNumber
FROM Sales.SalesOrderHeader AS h WHERE h.CustomerID = @CustomerId
WINDOW BySale AS (PARTITION BY h.CustomerID ORDER BY h.OrderDate, h.SalesOrderID)
ORDER BY h.OrderDate, h.SalesOrderID;
