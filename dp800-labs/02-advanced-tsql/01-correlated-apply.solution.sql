-- Table of contents
-- Initial Setup
-- Task 1 - Find customers without orders
-- Task 2 - Find the latest customer order
-- Task 3 - Find above-average products
-- Task 4 - Find lapsed customers
-- Task 5 - Report high-revenue territories
-- Task 6 - Compare APPLY cardinality

-- Initial Setup
-- M2-01 solution.
USE AdventureWorks2022;
GO

-- Task 1 - Find customers without orders
-- NOT EXISTS expresses the anti-join and is safe if the inner set contains NULL.
SELECT c.CustomerID FROM Sales.Customer AS c
WHERE NOT EXISTS (SELECT 1 FROM Sales.SalesOrderHeader AS h WHERE h.CustomerID = c.CustomerID)
ORDER BY c.CustomerID;

-- NOT IN can evaluate to UNKNOWN for every nonmatch when the inner set contains a NULL.
SELECT c.CustomerID FROM Sales.Customer AS c
WHERE c.CustomerID NOT IN (SELECT h.CustomerID FROM Sales.SalesOrderHeader AS h WHERE h.CustomerID IS NOT NULL)
ORDER BY c.CustomerID;

-- Test a nonnullable right-hand key to distinguish a missing joined row.
SELECT c.CustomerID FROM Sales.Customer AS c
LEFT JOIN Sales.SalesOrderHeader AS h ON h.CustomerID = c.CustomerID
WHERE h.SalesOrderID IS NULL ORDER BY c.CustomerID;


-- Task 2 - Find the latest customer order
-- CROSS APPLY evaluates the ordered lookup per customer and returns only matches.
SELECT c.CustomerID, x.SalesOrderID, x.OrderDate
FROM Sales.Customer AS c
CROSS APPLY
(
    SELECT TOP (1) h.SalesOrderID, h.OrderDate FROM Sales.SalesOrderHeader AS h
    WHERE h.CustomerID = c.CustomerID ORDER BY h.OrderDate DESC, h.SalesOrderID DESC
) AS x ORDER BY c.CustomerID;


-- Task 3 - Find above-average products
-- The correlation compares every product only to its own subcategory.
SELECT p.ProductID, p.Name, p.ListPrice FROM Production.Product AS p
WHERE p.ListPrice > (SELECT AVG(q.ListPrice) FROM Production.Product AS q
                    WHERE q.ProductSubcategoryID = p.ProductSubcategoryID)
ORDER BY p.ProductID;


-- Task 4 - Find lapsed customers
SELECT MIN(OrderDate) AS FirstOrder, MAX(OrderDate) AS LastOrder FROM Sales.SalesOrderHeader;
DECLARE @First date = '20120101', @Next date = '20130101', @End date = '20140101';

-- EXCEPT performs the set difference and removes duplicate customer keys.
SELECT h.CustomerID FROM Sales.SalesOrderHeader AS h WHERE h.OrderDate >= @First AND h.OrderDate < @Next
EXCEPT
SELECT h.CustomerID FROM Sales.SalesOrderHeader AS h WHERE h.OrderDate >= @Next AND h.OrderDate < @End
ORDER BY CustomerID;

-- EXISTS and NOT EXISTS test membership without multiplying customer rows.
SELECT c.CustomerID FROM Sales.Customer AS c
WHERE EXISTS (SELECT 1 FROM Sales.SalesOrderHeader AS h
              WHERE h.CustomerID = c.CustomerID AND h.OrderDate >= @First AND h.OrderDate < @Next)
  AND NOT EXISTS (SELECT 1 FROM Sales.SalesOrderHeader AS h
                  WHERE h.CustomerID = c.CustomerID AND h.OrderDate >= @Next AND h.OrderDate < @End)
ORDER BY c.CustomerID;


-- Task 5 - Report high-revenue territories
-- HAVING filters the territory totals after grouping.
SELECT t.TerritoryID, t.Name, SUM(h.TotalDue) AS TotalDue
FROM Sales.SalesTerritory AS t JOIN Sales.SalesOrderHeader AS h ON h.TerritoryID = t.TerritoryID
GROUP BY t.TerritoryID, t.Name HAVING SUM(h.TotalDue) > 1000000 ORDER BY TotalDue DESC;


-- Task 6 - Compare APPLY cardinality
-- OUTER APPLY preserves customers with no orders. Counting its nullable key gives
-- the number of rows CROSS APPLY would return for the same lookup.
SELECT COUNT(*) AS OuterApplyRows, COUNT(x.SalesOrderID) AS CrossApplyRows
FROM Sales.Customer AS c
OUTER APPLY
(
    SELECT TOP (1) h.SalesOrderID FROM Sales.SalesOrderHeader AS h
    WHERE h.CustomerID = c.CustomerID ORDER BY h.OrderDate DESC, h.SalesOrderID DESC
) AS x;
