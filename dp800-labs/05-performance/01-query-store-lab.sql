-- Table of contents
-- Initial Setup
-- Task 1 - Configure Query Store
-- Task 2 - Create workload and run baseline reports
-- Task 3 - Diagnose performance
-- Task 4 - Optimize the same reports
-- Task 5 - Record evidence and configuration recommendations
-- Task 6 - Inspect Azure Query Performance Insight

-- Initial Setup
-- Plans, DMVs and Query Store
-- Disposable AdventureWorks2022; actual plans and one session.
-- Run tasks in order. Keep supporting queries and observed results under each task.
USE AdventureWorks2022;
GO

-- Task 1 - Configure Query Store
-- Enable READ_WRITE and AUTO capture; return actual state and capture mode. Temporarily disable PSP to
-- reproduce skew and preserve its original setting.


-- Record verification results here.

-- Task 2 - Create workload and run baseline reports
-- Create dbo.Dp800PerfOrders with OrderId PK, OrderDate, CustomerId, Amount and a wide Payload; seed
-- 200,000 rows across 2024–2025, 199990 for customer 1 and 10 for customer 2. Index OrderDate and
-- CustomerId separately. Report count of 2025 orders using a deliberately non-SARGable year predicate;
-- report total Amount for May 10–11, 2025 with noncovering date index; create dbo.usp_Dp800PerfSkew
-- returning total Amount by customer, compile for 2 then execute for 1. Capture IO, CPU, elapsed time
-- and actual plans.


-- Record verification results here.

-- Task 3 - Diagnose performance
-- Find the workload using sys.dm_exec_query_stats and sys.dm_exec_sql_text and Query Store
-- query/plan/runtime views; report executions and resource consumption. Inspect top consumers and
-- regressed queries.


-- Record verification results here.

-- Task 4 - Optimize the same reports
-- Rewrite the year predicate as a seekable range; add a covering date index for the May report; apply a
-- Query Store hint or force plan for skew. Rerun identical inputs, compare result equivalence and
-- performance for both skew values. Restore capture mode and PSP, clear temporary hint.


-- Record verification results here.

-- Task 5 - Record evidence and configuration recommendations
-- Save plans/date-before.sqlplan, date-after.sqlplan, cover-before.sqlplan, cover-after.sqlplan,
-- skew-before.sqlplan and skew-after.sqlplan. Fill comparison table with reads, CPU, elapsed and plan
-- changes. Explain OLTP considerations for MAXDOP, compatibility, IQP, ADR, RCSI and optimized locking.


-- Record verification results here.

-- Task 6 - Inspect Azure Query Performance Insight
-- Connect separately to the Azure SQL database from M4-03, dp800-ai. Confirm
-- Query Store is active. Run a report returning the number of securitydemo orders
-- per CustomerId ten times. In the Azure portal Query Performance Insight, find
-- the report over the relevant time window and record query ID/text, CPU, duration
-- and execution count. Explain how the portal relates to Query Store and identify
-- any delay before metrics appear. Restore any temporary capture-mode changes.

-- Record verification results here.
