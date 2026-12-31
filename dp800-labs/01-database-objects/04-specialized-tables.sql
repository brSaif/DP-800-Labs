-- Table of contents
-- Initial Setup
-- Task 1 - Configure memory-optimized storage
-- Task 2 - Create memory-optimized sessions
-- Task 3 - Create a social graph
-- Task 4 - Read remote product data

-- Initial Setup
-- Memory-optimized, graph and external tables
-- Dp800Lab on local SQL Server 2025 (Docker or installed instance); use synthetic data. External storage task requires a Parquet file and read-only access.
-- Run tasks in order. Keep supporting queries and observed results under each task.
USE Dp800Lab;
GO

-- Task 1 - Configure memory-optimized storage
-- Add a memory-optimized filegroup and container if missing, using the instance's default data directory.


-- Record verification results here.

-- Task 2 - Create memory-optimized sessions
-- Create dbo.VolatileSession and dbo.DurableSession with unique SessionId and required ExpiresAt.
-- Volatile rows must be lost on restart and use a hash index sized for about 1024 sessions; durable rows
-- must survive restart. Create native compiled dbo.PutVolatileSession accepting ID and expiry and
-- inserting atomically. Insert session 1 expiring 2026-12-01 12:00 in both tables; explain durability
-- choices.


-- Record verification results here.

-- Task 3 - Create a social graph
-- Create dbo.Person (PersonId, unique Name) as a node and dbo.Follows as a directed edge between
-- persons; prevent duplicate directed edges. Insert IDs 1–20 in order: Alice, Ben, Cara, Dev, Eva, Finn,
-- Gia, Hana, Ike, Jo, Kai, Lea, Moe, Nia, Omar, Pia, Quin, Rae, Sam, Tia. Insert directed edges 1→2,
-- 1→3, 2→1, 2→4, 3→4, 3→5, 4→6, 5→7, 6→8, 7→9, 8→10, 9→11, 10→12, 11→13, 12→14, 13→15, 14→16, 15→17,
-- 16→18, 17→19, 18→20. Preserve this fixture for M2-05.


-- Record verification results here.

-- Task 4 - Read remote product data
-- For a Parquet file products.parquet containing ProductId and Sku in Azure Blob Storage, configure
-- read-only credentials, external data source and Parquet format, create dbo.RemoteProducts and report
-- both columns. Show the equivalent one-off OPENROWSET query and explain when to use each. If storage is
-- unavailable, provide the parameterized SQL and identify the required infrastructure.


-- Record verification results here.
