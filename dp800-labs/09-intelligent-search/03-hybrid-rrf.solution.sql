-- Table of contents
-- Initial Setup
-- Task 1 - Implement hybrid search procedure
-- Task 2 - Compare the retrieval channels

-- Initial Setup
-- M9-03 solution. Azure SQL dp800-ai, after M8 embeddings and M9-01 full-text indexing.
-- The optional second parameter accepts an explicit CONTAINS expression.
-- With no override, FREETEXTTABLE uses the natural-language question.

-- Task 1 - Implement hybrid search procedure
CREATE OR ALTER PROCEDURE sales.usp_HybridSearch
    @q nvarchar(1000), @FullTextQuery nvarchar(1000) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    IF NULLIF(TRIM(@q), N'') IS NULL THROW 50041, 'Supply a search question.', 1;
    DECLARE @Vector vector(1536) = AI_GENERATE_EMBEDDINGS(@q USE MODEL Dp800Embeddings);
    SET @FullTextQuery = NULLIF(TRIM(@FullTextQuery), N'');

    DECLARE @TextCandidates TABLE (ProductId int PRIMARY KEY, TextScore int);
    IF @FullTextQuery IS NULL
        INSERT @TextCandidates
        SELECT TOP (50) r.[KEY], r.[RANK]
        FROM FREETEXTTABLE(sales.Product, (Name, Description), @q) AS r
        ORDER BY r.[RANK] DESC, r.[KEY];
    ELSE
        INSERT @TextCandidates
        SELECT TOP (50) r.[KEY], r.[RANK]
        FROM CONTAINSTABLE(sales.Product, (Name, Description), @FullTextQuery) AS r
        ORDER BY r.[RANK] DESC, r.[KEY];

    ;WITH Lexical AS
    (
        SELECT ProductId, ROW_NUMBER() OVER (ORDER BY TextScore DESC, ProductId) AS Position
        FROM @TextCandidates
    ), Semantic AS
    (
        SELECT TOP (50) ProductId,
               ROW_NUMBER() OVER (ORDER BY VECTOR_DISTANCE('cosine', Embedding, @Vector), ProductId) AS Position
        FROM sales.Product WHERE Embedding IS NOT NULL
        ORDER BY Position
    ), Channels AS
    (
        SELECT ProductId, Position, 'text' AS Channel FROM Lexical
        UNION ALL
        SELECT ProductId, Position, 'vector' AS Channel FROM Semantic
    ), Scores AS
    (
        SELECT ProductId, SUM(1.0 / (60 + Position)) AS RrfScore,
               MIN(CASE WHEN Channel = 'text' THEN Position END) AS FullTextPosition,
               MIN(CASE WHEN Channel = 'vector' THEN Position END) AS VectorPosition
        FROM Channels GROUP BY ProductId
    )
    SELECT p.ProductId, p.Name, s.FullTextPosition, s.VectorPosition, s.RrfScore
    FROM Scores AS s JOIN sales.Product AS p ON p.ProductId = s.ProductId
    ORDER BY s.RrfScore DESC, p.ProductId;
END;
GO

-- Task 2 - Compare the retrieval channels
EXEC sales.usp_HybridSearch N'Which saddle bags are waterproof?', N'"waterproof" AND "saddle bag"';
EXEC sales.usp_HybridSearch N'Which lights recharge over USB?', N'"USB" AND "recharg*"';
EXEC sales.usp_HybridSearch N'Which pumps fit Presta?', N'"Presta" AND "pump*"';
-- Re-sort by FullTextPosition or VectorPosition, skipping NULLs, to compare the
-- pure channels against RRF. Check top results against Bags, Lights and Tools
-- respectively. Exact terminology favors lexical matches such as USB and Presta.
-- Semantic retrieval can capture paraphrases such as storage that keeps gear dry.
-- Fusion promotes agreement. Record per-question top-10 relevance to pick a winner.
