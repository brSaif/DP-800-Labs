-- Table of contents
-- Initial Setup
-- Task 1 - Create full-text index
-- Task 2 - Run catalog search reports

-- Initial Setup
-- Full-text search
-- Azure SQL dp800-ai or local SQL Server Dp800AiLocal after M8-02, with full-text search installed.
-- Run tasks in order. Keep supporting queries and observed results under each task.

-- Task 1 - Create full-text index
-- Create Dp800Catalog and full-text index on sales.Product Name and Description, using its unique
-- primary key and automatic change tracking; check population status before queries.


-- Record verification results here.

-- Task 2 - Run catalog search reports
-- Return ProductId and Name for prefix recharg*, repair followed by tools within four terms, and
-- free-text 'bike lamp for night riding'. For each question 'Which saddle bags are waterproof?', 'Which
-- lights recharge over USB?', 'Which pumps fit Presta?' return top 10 matches with question, product ID,
-- name and full-text rank descending, breaking ties by ID.


-- Record verification results here.
