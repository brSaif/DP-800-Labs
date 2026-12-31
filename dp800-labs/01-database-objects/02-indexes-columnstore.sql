-- Table of contents
-- Initial Setup
-- Task 1 - Create benchmark data
-- Task 2 - Run baseline reports
-- Task 3 - Create a covering rowstore index
-- Task 4 - Create a filtered index
-- Task 5 - Create a columnstore index
-- Task 6 - Compare configurations

-- Initial Setup
-- Rowstore and columnstore indexes
-- Dp800Lab; enable actual execution plans; run in one session.
-- Run tasks in order. Keep supporting queries and observed results under each task.
USE Dp800Lab;
GO

-- Task 1 - Create benchmark data
-- Create sales.OrderLineBenchmark with these required columns:
--   LineId (unique clustered primary key), OrderId, ProductId, IsOpen,
--   Quantity (positive whole number), UnitPrice (positive exact amount).
-- Generate 1,000,000 lines, IDs 1 through 1,000,000, with five lines per
-- order (order IDs 1 through 200,000). Cycle product IDs 1 through 200.
-- Mark orders ending in 9 as open; all other orders are closed.
-- Cycle quantities 1–5 and unit prices 5.00–104.90 in increments of 0.10.
-- Order 149999 must contain five open lines.


-- Record verification results here.

-- Task 2 - Run baseline reports
-- Operations needs the open lines of order 149999: LineId, ProductId, Quantity, UnitPrice. Finance needs
-- total revenue (Quantity × UnitPrice) per ProductId across all lines. Run both reports without
-- secondary indexes, warm each workload then record logical reads, elapsed time and actual plan.


-- Record verification results here.

-- Task 3 - Create a covering rowstore index
-- Create a nonclustered covering index for the operations report. Run both reports again with unchanged
-- parameters and collect the same metrics. Remove the index before the next experiment.


-- Record verification results here.

-- Task 4 - Create a filtered index
-- Create a covering index limited to open lines. Repeat both reports and metrics; remove it before the
-- next experiment.


-- Record verification results here.

-- Task 5 - Create a columnstore index
-- Create a nonclustered columnstore index suitable for the revenue report while retaining the clustered
-- primary key. Repeat both reports and collect LOB/segment reads and plan operators too.


-- Record verification results here.

-- Task 6 - Compare configurations
-- Record the second, warmed execution of both reports for each configuration.
-- Include logical reads, elapsed milliseconds and relevant actual plan operators.
-- For columnstore, include LOB reads and segment statistics.
--
-- Configuration        | Operations reads/ms | Finance reads/ms | Plan observations
-- Clustered baseline   |                     |                  |
-- Covering rowstore    |                     |                  |
-- Filtered rowstore    |                     |                  |
-- Columnstore          |                     |                  |
--
-- Recommend an index for each report based on your measured evidence.


-- Record verification results here.
