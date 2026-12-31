-- Table of contents
-- Initial Setup
-- Task 1 - Report employee management chains
-- Task 2 - Rank product revenue
-- Task 3 - Compare running-total frames
-- Task 4 - Report monthly revenue change
-- Task 5 - Find consecutive-day ordering streaks
-- Task 6 - Reuse a named window

-- Initial Setup
-- CTEs and window functions
-- AdventureWorks2022; run in one session.
-- Run tasks in order. Keep supporting queries and observed results under each task.
USE AdventureWorks2022;
GO

-- Task 1 - Report employee management chains
-- Using a recursive CTE over HumanResources.Employee and Person.Person, return BusinessEntityID, depth
-- from CEO (zero) and full name chain separated by >, ordered by OrganizationNode.


-- Record verification results here.

-- Task 2 - Rank product revenue
-- Sum Sales.SalesOrderDetail.LineTotal by product and product category across all orders. Return
-- category ID, product ID, revenue, ROW_NUMBER, RANK and DENSE_RANK for rows in the top three by any
-- method. Resolve ROW_NUMBER ties by ProductID; show differences using revenues 100,90,90,80.


-- Record verification results here.

-- Task 3 - Compare running-total frames
-- Select a customer with multiple orders on the same day. Return customer, order ID, date, TotalDue and
-- cumulative total by ROWS (date and ID) versus default RANGE (date only). Also demonstrate with daily
-- amounts 10 and 20 on one day, 5 the next.


-- Record verification results here.

-- Task 4 - Report monthly revenue change
-- Return calendar month, sum of TotalDue and percentage change versus the preceding calendar month,
-- chronological. Use LAG; return NULL for missing or zero prior revenue or gaps in calendar months.


-- Record verification results here.

-- Task 5 - Find consecutive-day ordering streaks
-- Return CustomerID, StartDay, EndDay and Days for streaks of at least two consecutive distinct order
-- dates, longest first, then customer and start date.


-- Record verification results here.

-- Task 6 - Reuse a named window
-- For the customer from Task 3, return CustomerID, SalesOrderID, OrderDate, running total and sequential
-- sale number using a shared WINDOW definition ordered by date and ID.


-- Record verification results here.
