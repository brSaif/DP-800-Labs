-- Table of contents
-- Initial Setup
-- Task 1 - Implement embedding refresh
-- Task 2 - Compare change mechanisms

-- Initial Setup
-- Keeping embeddings fresh
-- Azure SQL dp800-ai or local SQL Server Dp800AiLocal after M8-02.
-- Run tasks in order. Keep supporting queries and observed results under each task.

-- Task 1 - Implement embedding refresh
-- Implement an update-trigger plus scheduled refresh or a Change Tracking worker. Changes to Name,
-- Description or Category invalidate the vector; unchanged values and price-only edits do not. Generate
-- missing vectors outside the edit transaction in bounded batches, preserve newer concurrent edits,
-- retry failures, and configure a five-minute schedule with least privilege. Update one product
-- description, report pending immediately and refreshed after the scheduled run.
-- Use Azure Elastic Jobs for Azure SQL or SQL Server Agent for the local instance.
-- Complete refresh before creating a legacy vector index in M9-02.


-- Record verification results here.

-- Task 2 - Compare change mechanisms
-- Produce a table comparing trigger/job, Change Tracking, Functions SQL trigger, Logic Apps, CDC, CES
-- and Foundry ingestion/indexer by latency, cost/coupling and failure recovery.


-- Record verification results here.
