-- Table of contents
-- Initial Setup
-- Task 1 - Inspect and normalize a vector
-- Task 2 - Build and compare vector searches
-- Task 3 - Explain search choices

-- Initial Setup
-- Exact and approximate vector search
-- Azure SQL dp800-ai or local SQL Server Dp800AiLocal after M8-01 and M8-02.
-- Local SQL Server 2025: enable preview features, use the local solution and stop the refresh job
-- before creating the earlier read-only vector index. Ensure all product vectors are refreshed.
-- Run tasks in order. Keep supporting queries and observed results under each task.

-- Task 1 - Inspect and normalize a vector
-- Embed 'waterproof saddle bag', report dimension count and L2 norm after normalization; explain dot
-- product and cosine behavior.
-- Estimate raw float32 storage for a 1536-dimensional embedding. Compare cosine,
-- Euclidean and negative dot-product distance from [1,0] to [2,0] and [0,1].


-- Record verification results here.

-- Task 2 - Build and compare vector searches
-- Ensure at least 100 product vectors, create a cosine DiskANN index. For the same three questions in
-- M9-01, generate one vector per question and return top 10 exact neighbors and approximate neighbors
-- with question, method, ProductId, Name and cosine distance ascending. Exclude missing vectors and
-- resolve exact ties by ID; inspect actual plans for index usage.


-- Record verification results here.

-- Task 3 - Explain search choices
-- Compare exact recall, selective filters and small sets with approximate search latency and recall
-- tradeoffs on large catalogs.
-- Identify the supported vector index algorithm and explain why the index metric must
-- match the search metric and the embedding model's recommended similarity measure.


-- Record verification results here.
