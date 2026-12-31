-- Table of contents
-- Initial Setup
-- Task 1 - Find customers without orders
-- Task 2 - Find the latest customer order
-- Task 3 - Find above-average products
-- Task 4 - Find lapsed customers
-- Task 5 - Report high-revenue territories
-- Task 6 - Compare APPLY cardinality

-- Initial Setup
-- Joins, APPLY and correlated queries
-- AdventureWorks2022.
-- Run tasks in order. Keep supporting queries and observed results under each task.
USE AdventureWorks2022;
GO

-- Task 1 - Find customers without orders
-- Return CustomerID in ascending order for every Sales.Customer with no Sales.SalesOrderHeader. Produce
-- equivalent NOT EXISTS, NOT IN and LEFT JOIN versions; explain NULL behavior.


-- Record verification results here.

-- Task 2 - Find the latest customer order
-- Return CustomerID, SalesOrderID and OrderDate for each customer who ordered, using CROSS APPLY. Break
-- same-date ties by highest SalesOrderID; order by CustomerID.


-- Record verification results here.

-- Task 3 - Find above-average products
-- Return ProductID, Name, ListPrice for products priced strictly above their own subcategory average
-- using a correlated subquery; omit products without a subcategory; sort by ProductID.


-- Record verification results here.

-- Task 4 - Find lapsed customers
-- Inspect minimum/maximum order date. Return unique IDs for customers who ordered in 2012 but never in
-- 2013, ascending. Use EXCEPT and then EXISTS/NOT EXISTS; compare results.


-- Record verification results here.

-- Task 5 - Report high-revenue territories
-- Return TerritoryID, Name and sum of TotalDue across all orders for territories exceeding 1,000,000,
-- descending by total; use GROUP BY and HAVING.


-- Record verification results here.

-- Task 6 - Compare APPLY cardinality
-- Using the latest-order lookup, report the count of all customers with OUTER APPLY and the count
-- matching CROSS APPLY. Explain the missing-order rows.


-- Record verification results here.
