-- Table of contents
-- Initial Setup
-- Task 1 - Inspect and normalize a vector
-- Task 2 - Build and compare vector searches
-- Task 3 - Explain search choices

-- Initial Setup
-- M9-02 local solution. Connect to Dp800AiLocal after the local M8 labs.
-- SQL Server 2025 preview uses the earlier DiskANN syntax with TOP_N.
-- Disable Dp800LocalRefreshEmbeddings and wait for active executions before this task.
-- Earlier vector indexes make sales.Product read-only; drop the index before further updates.
-- See https://learn.microsoft.com/sql/t-sql/functions/vector-search-transact-sql
SET ANSI_NULLS, ANSI_PADDING, ANSI_WARNINGS, ARITHABORT, CONCAT_NULL_YIELDS_NULL, QUOTED_IDENTIFIER ON;
SET NUMERIC_ROUNDABORT OFF;
GO

-- Task 1 - Inspect and normalize a vector
DECLARE @Example vector(1536) = AI_GENERATE_EMBEDDINGS(N'waterproof saddle bag' USE MODEL Dp800Embeddings);
DECLARE @Unit vector(1536) = VECTOR_NORMALIZE(@Example, 'norm2');
SELECT VECTORPROPERTY(@Example, 'Dimensions') AS Dimensions,
       VECTOR_NORM(@Unit, 'norm2') AS L2Norm; -- Expect 1536 and approximately 1.
-- Unit-length vectors make dot-product similarity reflect directional similarity
-- instead of magnitude. Cosine distance already accounts for lengths.
-- A float32 vector uses four bytes per dimension: 1536 * 4 = 6144 bytes of raw
-- elements, excluding metadata, row overhead and the vector index itself.
DECLARE @Reference vector(2) = '[1,0]', @Parallel vector(2) = '[2,0]', @Orthogonal vector(2) = '[0,1]';
SELECT 'Parallel' AS Pair, VECTOR_DISTANCE('cosine', @Reference, @Parallel) AS CosineDistance,
       VECTOR_DISTANCE('euclidean', @Reference, @Parallel) AS EuclideanDistance,
       VECTOR_DISTANCE('dot', @Reference, @Parallel) AS NegativeDotProduct
UNION ALL
SELECT 'Orthogonal', VECTOR_DISTANCE('cosine', @Reference, @Orthogonal),
       VECTOR_DISTANCE('euclidean', @Reference, @Orthogonal),
       VECTOR_DISTANCE('dot', @Reference, @Orthogonal);
-- Parallel: 0, 1, -2. Orthogonal: 1, sqrt(2), 0.
GO

-- Task 2 - Build and compare vector searches

IF EXISTS (SELECT 1 FROM sales.Product WHERE Embedding IS NULL)
    THROW 50043, 'Refresh all missing embeddings and stop the local refresh job before indexing.', 1;
IF (SELECT COUNT(*) FROM sales.Product WHERE Embedding IS NOT NULL) < 100
    THROW 50040, 'Load at least 100 product embeddings before creating the vector index.', 1;
CREATE VECTOR INDEX IX_Product_Embedding ON sales.Product (Embedding)
WITH (METRIC = 'cosine', TYPE = 'DiskANN');
GO

DECLARE @Questions TABLE (Id int PRIMARY KEY, Question nvarchar(200));
INSERT @Questions VALUES (1,N'Which saddle bags are waterproof?'),
                         (2,N'Which lights recharge over USB?'),
                         (3,N'Which pumps fit Presta?');
DECLARE @Id int = 1, @Text nvarchar(200), @Query vector(1536);
WHILE @Id <= 3
BEGIN
    SELECT @Text = Question FROM @Questions WHERE Id = @Id;
    SET @Query = AI_GENERATE_EMBEDDINGS(@Text USE MODEL Dp800Embeddings);

    SELECT TOP (10) @Text AS Question, 'ENN' AS SearchMethod, p.ProductId, p.Name,
        VECTOR_DISTANCE('cosine', p.Embedding, @Query) AS Distance
    FROM sales.Product AS p
    WHERE p.Embedding IS NOT NULL
    ORDER BY Distance, p.ProductId;

    SELECT @Text AS Question, 'ANN' AS SearchMethod, p.ProductId, p.Name, s.distance AS Distance
    FROM VECTOR_SEARCH(TABLE = sales.Product AS p, COLUMN = Embedding,
                       SIMILAR_TO = @Query, METRIC = 'cosine', TOP_N = 10) AS s
    ORDER BY s.distance, p.ProductId;
    SET @Id += 1;
END;

-- Task 3 - Explain search choices
-- Enable actual plans to confirm index use. The optimizer can choose exact search
-- for a small input. ENN suits small/strongly filtered sets and exact top-k.
-- ANN suits larger sets where reduced latency justifies measured recall loss.
-- DiskANN is the supported vector index algorithm. Index and VECTOR_SEARCH metrics
-- must match to use the index. Choose the metric recommended for the embedding model.
-- https://learn.microsoft.com/sql/t-sql/statements/create-vector-index-transact-sql
