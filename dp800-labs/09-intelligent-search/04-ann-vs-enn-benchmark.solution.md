# M9-04 solution · ANN recall and latency

## Table of contents

- [Initial Setup](#initial-setup)
- [Task 1 - Benchmark exact and approximate retrieval](#task-1---benchmark-exact-and-approximate-retrieval)
- [Task 2 - Evaluate recall, latency and filtering](#task-2---evaluate-recall-latency-and-filtering)
- [Task 3 - Measure hybrid search performance](#task-3---measure-hybrid-search-performance)

## Initial Setup

Azure SQL dp800-ai after M9-01, M9-02 and M9-03.

Connect to `dp800-ai` after M9-02. Use current DiskANN syntax and the M8 fixtures. This script generates each embedding once, then times four searches using that same vector. Run once to warm the workload, then run again to record the results. Run a few representative queries separately with actual plans enabled to avoid collecting plans during the timing pass. [VECTOR_SEARCH](https://learn.microsoft.com/sql/t-sql/functions/vector-search-transact-sql)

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
    SELECT a.ProductId, a.Category, a.distance
    FROM
    (
        SELECT TOP (10) WITH APPROXIMATE t.ProductId, t.Category, s.distance
        FROM VECTOR_SEARCH(TABLE = sales.Product AS t, COLUMN = Embedding,
                           SIMILAR_TO = @Query, METRIC = 'cosine') AS s
        ORDER BY s.distance
    ) AS a;
    SET @AnnUs = DATEDIFF_BIG(microsecond, @Started, SYSUTCDATETIME());

    SET @Started = SYSUTCDATETIME();
    INSERT @ExactFiltered
    SELECT TOP (10) ProductId FROM sales.Product
    WHERE Embedding IS NOT NULL AND Category = N'Bags'
    ORDER BY VECTOR_DISTANCE('cosine', Embedding, @Query), ProductId;
    SET @EnnFilterUs = DATEDIFF_BIG(microsecond, @Started, SYSUTCDATETIME());

    SET @Started = SYSUTCDATETIME();
    INSERT @AnnFiltered
    SELECT a.ProductId, a.Category, a.distance
    FROM
    (
        SELECT TOP (10) WITH APPROXIMATE t.ProductId, t.Category, s.distance
        FROM VECTOR_SEARCH(TABLE = sales.Product AS t, COLUMN = Embedding,
                           SIMILAR_TO = @Query, METRIC = 'cosine') AS s
        WHERE t.Category = N'Bags'
        ORDER BY s.distance
    ) AS a;
    SET @AnnFilterUs = DATEDIFF_BIG(microsecond, @Started, SYSUTCDATETIME());

    DECLARE @ExactCount int = (SELECT COUNT(*) FROM @Exact);
    DECLARE @FilterCount int = (SELECT COUNT(*) FROM @ExactFiltered);
    INSERT @Results VALUES
      (@Id, 'ENN', @EnnUs, @ExactCount, @ExactCount, @ExactCount),
      (@Id, 'ANN', @AnnUs, (SELECT COUNT(*) FROM @Ann), @ExactCount,
       (SELECT COUNT(*) FROM @Ann AS a JOIN @Exact AS e ON e.ProductId = a.ProductId)),
      (@Id, 'ENN filtered', @EnnFilterUs, @FilterCount, @FilterCount, @FilterCount),
      (@Id, 'ANN iterative', @AnnFilterUs, (SELECT COUNT(*) FROM @AnnFiltered), @FilterCount,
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
| ANN iterative filter | | | Confirm whether the engine used iterative filtering or chose exact search |
| ANN postfilter | | Uses the unfiltered ANN result | Filtering the top ten may leave fewer than ten rows |

Use exact search for this small fixture or selective predicates when latency is acceptable. At catalog scale, choose ANN only after checking both latency and recall against a representative workload. For filtered top ten, prefer filtering inside the search or use filtered ENN. Compare the hybrid search separately against human relevance labels because lexical signals can improve relevance even when the results differ from ENN.

## Task 3 - Measure hybrid search performance

Run this as a separate batch. The labels are derived from the known synthetic product families; verify them against the descriptions before testing. The semantic and hybrid timings include their embedding API request. The hybrid timing includes the procedure's complete result materialization and top-ten selection, as it would for a client consuming this procedure.

~~~sql
DECLARE @Questions TABLE (Id int PRIMARY KEY, Question nvarchar(200), SearchTerm nvarchar(100));
INSERT @Questions VALUES
    (1, N'Which saddle bags are waterproof?', N'"waterproof" AND "saddle bag"'),
    (2, N'Which lights recharge over USB?', N'"USB" AND "recharg*"'),
    (3, N'Which pumps fit Presta?', N'"Presta" AND "pump*"');

DECLARE @Relevant TABLE (QueryId int, ProductId int, PRIMARY KEY (QueryId, ProductId));
INSERT @Relevant
SELECT 1, ProductId FROM sales.Product WHERE Name LIKE N'Waterproof saddle bag%'
UNION ALL SELECT 2, ProductId FROM sales.Product
  WHERE Name LIKE N'USB rear light%' OR Name LIKE N'Headlight%'
UNION ALL SELECT 3, ProductId FROM sales.Product WHERE Name LIKE N'Floor tire pump%';

DECLARE @Hits TABLE (ProductId int PRIMARY KEY);
DECLARE @Hybrid TABLE (ProductId int PRIMARY KEY, Name nvarchar(120),
    FullTextPosition bigint NULL, VectorPosition bigint NULL, RrfScore decimal(38,20));
DECLARE @Metrics TABLE (Pass int, QueryId int, Method varchar(15), ElapsedUs bigint,
    ResultCount int, RelevantCount int);
DECLARE @Pass int = 0, @Id int, @Question nvarchar(200), @Term nvarchar(100),
    @Started datetime2(7), @Elapsed bigint, @Vector vector(1536);

WHILE @Pass <= 3
BEGIN
    SET @Id = 1;
    WHILE @Id <= 3
    BEGIN
        SELECT @Question = Question, @Term = SearchTerm FROM @Questions WHERE Id = @Id;
        DELETE FROM @Hits;
        SET @Started = SYSUTCDATETIME();
        INSERT @Hits SELECT TOP (10) r.[KEY]
        FROM CONTAINSTABLE(sales.Product, (Name, Description), @Term) AS r
        ORDER BY r.[RANK] DESC, r.[KEY];
        SET @Elapsed = DATEDIFF_BIG(microsecond, @Started, SYSUTCDATETIME());
        INSERT @Metrics SELECT @Pass, @Id, 'Full-text', @Elapsed, COUNT(*), COUNT(r.ProductId)
        FROM @Hits AS h LEFT JOIN @Relevant AS r ON r.QueryId = @Id AND r.ProductId = h.ProductId;

        DELETE FROM @Hits;
        SET @Started = SYSUTCDATETIME();
        SET @Vector = AI_GENERATE_EMBEDDINGS(@Question USE MODEL Dp800Embeddings);
        INSERT @Hits SELECT TOP (10) ProductId FROM sales.Product WHERE Embedding IS NOT NULL
        ORDER BY VECTOR_DISTANCE('cosine', Embedding, @Vector), ProductId;
        SET @Elapsed = DATEDIFF_BIG(microsecond, @Started, SYSUTCDATETIME());
        INSERT @Metrics SELECT @Pass, @Id, 'ENN', @Elapsed, COUNT(*), COUNT(r.ProductId)
        FROM @Hits AS h LEFT JOIN @Relevant AS r ON r.QueryId = @Id AND r.ProductId = h.ProductId;

        DELETE FROM @Hits;
        DELETE FROM @Hybrid;
        SET @Started = SYSUTCDATETIME();
        INSERT @Hybrid EXEC sales.usp_HybridSearch @q = @Question, @FullTextQuery = @Term;
        INSERT @Hits SELECT TOP (10) ProductId FROM @Hybrid ORDER BY RrfScore DESC, ProductId;
        SET @Elapsed = DATEDIFF_BIG(microsecond, @Started, SYSUTCDATETIME());
        INSERT @Metrics SELECT @Pass, @Id, 'Hybrid', @Elapsed, COUNT(*), COUNT(r.ProductId)
        FROM @Hits AS h LEFT JOIN @Relevant AS r ON r.QueryId = @Id AND r.ProductId = h.ProductId;
        SET @Id += 1;
    END;
    SET @Pass += 1;
END;

SELECT Pass, QueryId, Method, ResultCount, RelevantCount,
       ElapsedUs / 1000.0 AS ElapsedMs, RelevantCount / 10.0 AS PrecisionAt10
FROM @Metrics WHERE Pass > 0 ORDER BY QueryId, Pass, Method;
SELECT Method, AVG(ElapsedUs / 1000.0) AS MeanMs,
       AVG(RelevantCount / 10.0) AS MeanPrecisionAt10
FROM @Metrics WHERE Pass > 0 GROUP BY Method ORDER BY Method;
~~~

| Method | Mean end-to-end ms | Mean precision@10 | Notes |
| --- | --- | --- | --- |
| Full-text | | | |
| ENN | | | |
| Hybrid | | | |

Zero returned results yield zero precision with the fixed denominator of ten. Inspect the per-question results before drawing conclusions. These results include model endpoint latency and are affected by throttling, so repeat the benchmark to establish variability.
