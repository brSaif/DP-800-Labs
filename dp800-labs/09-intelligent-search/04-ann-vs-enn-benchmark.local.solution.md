# M9-04 local solution · ANN recall and latency

## Table of contents

- [Initial Setup](#initial-setup)
- [Task 1 - Benchmark exact and approximate retrieval](#task-1---benchmark-exact-and-approximate-retrieval)
- [Task 2 - Evaluate recall, latency and filtering](#task-2---evaluate-recall-latency-and-filtering)
- [Task 3 - Measure hybrid search performance](#task-3---measure-hybrid-search-performance)

## Initial Setup

Local SQL Server 2025 Dp800AiLocal after M9-01, M9-02 (local solution) and M9-03.

Connect to `Dp800AiLocal` after M9-02. Use the earlier DiskANN `TOP_N` syntax and the M8 fixtures. This version supports post-filtering only. Compare retrieving 10 candidates versus oversampling 50 candidates, then applying the Bags filter. This script generates each embedding once, then times four searches using that same vector. Run once to warm the workload, then run again to record the results. Run a few representative queries separately with actual plans enabled to avoid collecting plans during the timing pass. [VECTOR_SEARCH](https://learn.microsoft.com/sql/t-sql/functions/vector-search-transact-sql)

## Task 1 - Benchmark exact and approximate retrieval

~~~sql
SET NOCOUNT ON;
SET STATISTICS TIME ON;
DECLARE @Questions TABLE (Id int PRIMARY KEY, QueryText nvarchar(200));
INSERT @Questions VALUES
(1,N'waterproof saddle bag'),(2,N'bright rear light'),(3,N'Presta floor pump'),
(4,N'helmet for long rides'),(5,N'bag that fits around a bottle cage'),
(6,N'rechargeable headlamp'),(7,N'cycling storage in rain'),(8,N'bike lamp for commuting'),
(9,N'pressure gauge for tires'),(10,N'red seatpost light'),
(11,N'carry tools in a bicycle bag'),(12,N'roll-top rain protection'),
(13,N'adjustable touring helmet'),(14,N'Schrader pump'),
(15,N'front light for night cycling'),(16,N'touring accessory storage'),
(17,N'compact frame storage with repair tools'),(18,N'USB charging for cycle lights'),
(19,N'bicycle safety at night'),(20,N'dry storage during a storm');
DECLARE @Results TABLE
(
    QueryId int, Method varchar(20), ElapsedUs bigint,
    ResultCount int, ExactCount int, Matches int
);
DECLARE @Exact TABLE (ProductId int PRIMARY KEY);
DECLARE @ExactFiltered TABLE (ProductId int PRIMARY KEY);
DECLARE @Ann TABLE (ProductId int PRIMARY KEY, Category nvarchar(50), Distance float);
DECLARE @AnnFiltered TABLE (ProductId int PRIMARY KEY, Category nvarchar(50), Distance float);
DECLARE @Id int = 1, @Text nvarchar(200), @Query vector(1536), @Started datetime2(7);
DECLARE @EnnUs bigint, @AnnUs bigint, @EnnFilterUs bigint, @AnnFilterUs bigint;

WHILE @Id <= 20
BEGIN
    SELECT @Text = QueryText FROM @Questions WHERE Id = @Id;
    SET @Query = AI_GENERATE_EMBEDDINGS(@Text USE MODEL Dp800Embeddings);
    DELETE FROM @Exact;
    DELETE FROM @ExactFiltered;
    DELETE FROM @Ann;
    DELETE FROM @AnnFiltered;

    SET @Started = SYSUTCDATETIME();
    INSERT @Exact
    SELECT TOP (10) ProductId FROM sales.Product
    WHERE Embedding IS NOT NULL
    ORDER BY VECTOR_DISTANCE('cosine', Embedding, @Query), ProductId;
    SET @EnnUs = DATEDIFF_BIG(microsecond, @Started, SYSUTCDATETIME());

    SET @Started = SYSUTCDATETIME();
    INSERT @Ann
    SELECT t.ProductId, t.Category, s.distance
    FROM VECTOR_SEARCH(TABLE = sales.Product AS t, COLUMN = Embedding,
                       SIMILAR_TO = @Query, METRIC = 'cosine', TOP_N = 10) AS s;
    SET @AnnUs = DATEDIFF_BIG(microsecond, @Started, SYSUTCDATETIME());

    SET @Started = SYSUTCDATETIME();
    INSERT @ExactFiltered
    SELECT TOP (10) ProductId FROM sales.Product
    WHERE Embedding IS NOT NULL AND Category = N'Bags'
    ORDER BY VECTOR_DISTANCE('cosine', Embedding, @Query), ProductId;
    SET @EnnFilterUs = DATEDIFF_BIG(microsecond, @Started, SYSUTCDATETIME());

    SET @Started = SYSUTCDATETIME();
    INSERT @AnnFiltered
    SELECT TOP (10) t.ProductId, t.Category, s.distance
    FROM VECTOR_SEARCH(TABLE = sales.Product AS t, COLUMN = Embedding,
                       SIMILAR_TO = @Query, METRIC = 'cosine', TOP_N = 50) AS s
    WHERE t.Category = N'Bags'
    ORDER BY s.distance, t.ProductId;
    SET @AnnFilterUs = DATEDIFF_BIG(microsecond, @Started, SYSUTCDATETIME());

    DECLARE @ExactCount int = (SELECT COUNT(*) FROM @Exact);
    DECLARE @FilterCount int = (SELECT COUNT(*) FROM @ExactFiltered);
    INSERT @Results VALUES
      (@Id, 'ENN', @EnnUs, @ExactCount, @ExactCount, @ExactCount),
      (@Id, 'ANN', @AnnUs, (SELECT COUNT(*) FROM @Ann), @ExactCount,
       (SELECT COUNT(*) FROM @Ann AS a JOIN @Exact AS e ON e.ProductId = a.ProductId)),
      (@Id, 'ENN filtered', @EnnFilterUs, @FilterCount, @FilterCount, @FilterCount),
      (@Id, 'ANN oversampled', @AnnFilterUs, (SELECT COUNT(*) FROM @AnnFiltered), @FilterCount,
       (SELECT COUNT(*) FROM @AnnFiltered AS a JOIN @ExactFiltered AS e ON e.ProductId = a.ProductId)),
      (@Id, 'ANN postfilter', NULL, (SELECT COUNT(*) FROM @Ann WHERE Category = N'Bags'), @FilterCount,
       (SELECT COUNT(*) FROM @Ann AS a JOIN @ExactFiltered AS e ON e.ProductId = a.ProductId
        WHERE a.Category = N'Bags'));
    SET @Id += 1;
END;
SET STATISTICS TIME OFF;

SELECT QueryId, Method, ResultCount, ExactCount, Matches,
       1.0 * Matches / NULLIF(ExactCount, 0) AS RecallAt10, ElapsedUs
FROM @Results ORDER BY QueryId, Method;
SELECT Method, COUNT(*) AS Queries, AVG(1.0 * ResultCount) AS MeanRows,
       AVG(1.0 * Matches / NULLIF(ExactCount, 0)) AS MeanRecallAt10,
       AVG(ElapsedUs / 1000.0) AS MeanMs
FROM @Results GROUP BY Method ORDER BY Method;
~~~

## Task 2 - Evaluate recall, latency and filtering

The benchmark compares exact top ten IDs with the approximate top ten IDs. Each filtered comparison uses the exact filtered result as its reference. When fewer than ten rows qualify, the denominator is the number of exact results. If distances tie at the cutoff, inspect the tied rows before interpreting ID disagreement as a relevance difference.

| Search | Mean recall@10 | Mean ms | Actual plan |
| --- | --- | --- | --- |
| ENN | 1.00 by definition | | Expect a distance calculation and top sort |
| ANN | | | Confirm whether the optimizer chose DiskANN |
| ENN filtered | 1.00 by definition | | Confirm the filter reduces exact candidates |
| ANN oversampled filter | | | Retrieve 50 candidates, then filter to Bags and retain up to 10 |
| ANN postfilter | | Uses the unfiltered ANN result | Filtering the top ten may leave fewer than ten rows |

Use exact search for this small fixture or selective predicates when latency is acceptable. At catalog scale, choose ANN only after checking both latency and recall against a representative workload. For filtered top ten on this SQL Server implementation, compare oversampling with filtered ENN. The older index does not support true iterative filtering, so a fixed candidate count can still return fewer than ten qualifying rows. Compare the hybrid search separately against human relevance labels because lexical signals can improve relevance even when the results differ from ENN.

## Task 3 - Measure hybrid search performance

Run the complete [Task 3 SQL block and result table](04-ann-vs-enn-benchmark.solution.md#task-3---measure-hybrid-search-performance) in `Dp800AiLocal`. It uses the shared full-text, exact vector and hybrid procedures and the Gemini model registered under the same name. The three measured methods use identical retrieval logic on both tracks. Report Gemini endpoint latency as part of the vector and hybrid end-to-end measurements.