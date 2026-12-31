-- Table of contents
-- Initial Setup
-- Task 1 - Create monthly sales partitions
-- Task 2 - Report January sales
-- Task 3 - Archive January
-- Task 4 - Slide the partition window

-- Initial Setup
-- Monthly partitioning
-- Dp800Lab; enable actual execution plans.
-- Run tasks in order. Keep supporting queries and observed results under each task.
USE Dp800Lab;
GO

-- Task 1 - Create monthly sales partitions
-- Create pfSalesMonth and psSalesMonth with range-right boundaries at the start of each month
-- January–December 2026 on PRIMARY. Create sales.SalesHistory (SaleDate, SaleId, Amount) with a
-- clustered unique key including SaleDate, partitioned by SaleDate. Seed three rows per month dated the
-- 15th, distinct sale IDs and amount 25.


-- Record verification results here.

-- Task 2 - Report January sales
-- Return SaleDate, SaleId and Amount for January 2026 only using a date range. Inspect actual partitions
-- accessed and record evidence of elimination.


-- Record verification results here.

-- Task 3 - Archive January
-- Create an empty sales.SalesHistoryArchiveJan compatible with the January partition and restrict its
-- dates to January 2026. Report per-table partition row counts before and after switching January out.
-- Verify three rows moved without copying and January is empty in live storage.


-- Record verification results here.

-- Task 4 - Slide the partition window
-- Merge the obsolete January boundary and split at January 1, 2027. Report live partition numbers and
-- row counts, verify 33 remaining live rows and an empty future partition, and explain splitting
-- populated versus empty partitions.


-- Record verification results here.
