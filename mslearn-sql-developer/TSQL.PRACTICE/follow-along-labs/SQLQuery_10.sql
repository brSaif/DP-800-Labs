CREATE FULLTEXT CATALOG ProductReviewCatalog AS DEFAULT;
GO

CREATE FULLTEXT INDEX ON dbo.ProductReview(
    ReviewTitle LANGUAGE 1033,
    ReviewText  LANGUAGE 1033
)
KEY INDEX PK_ProductReview
ON ProductReviewCatalog
WITH (CHANGE_TRACKING AUTO)
GO

 -- Check full-text index status
 SELECT 
     OBJECTPROPERTY(OBJECT_ID('dbo.ProductReview'), 'TableFullTextPopulateStatus') AS PopulateStatus,
     OBJECTPROPERTY(OBJECT_ID('dbo.ProductReview'), 'TableHasActiveFulltextIndex') AS HasActiveIndex;
 GO

  -- Find reviews that contain the word "puncture"
 SELECT 
     r.ReviewTitle,
     r.ReviewText,
     r.Rating,
     p.Name AS ProductName
 FROM dbo.ProductReview r
 INNER JOIN SalesLT.Product p ON r.ProductID = p.ProductID
 WHERE CONTAINS(r.ReviewText, 'puncture');
 GO

  -- Find reviews about gloves and warmth
 SELECT TOP 10
     r.ReviewTitle,
     r.ReviewText,
     r.Rating,
     p.Name AS ProductName
 FROM dbo.ProductReview r
 INNER JOIN SalesLT.Product p ON r.ProductID = p.ProductID
 WHERE FREETEXT(r.ReviewText, 'warm gloves for cold winter commuting');
 GO

  -- Search with ranking scores
 SELECT TOP 10
     r.ReviewTitle,
     r.ReviewText,
     r.Rating,
     p.Name AS ProductName,
     ft.[RANK] AS FullTextRank
 FROM dbo.ProductReview r
 INNER JOIN SalesLT.Product p ON r.ProductID = p.ProductID
 INNER JOIN CONTAINSTABLE(dbo.ProductReview, (ReviewTitle, ReviewText), 
     'FORMSOF(INFLECTIONAL, mountain) AND FORMSOF(INFLECTIONAL, trail)') AS ft
     ON r.ReviewID = ft.[KEY]
 ORDER BY ft.[RANK] DESC;
 GO

  -- Find reviews with words starting with "comfort"
 SELECT 
     r.ReviewTitle,
     r.ReviewText,
     r.Rating,
     p.Name AS ProductName
 FROM dbo.ProductReview r
 INNER JOIN SalesLT.Product p ON r.ProductID = p.ProductID
 WHERE CONTAINS(r.ReviewText, '"comfort*"');
 GO



-- Search with vector similarity
 -- Exact vector search using VECTOR_DISTANCE
 DECLARE @searchText NVARCHAR(1000) = 'comfortable seat for long distance touring';
 DECLARE @searchVector VECTOR(1536);

 SELECT @searchVector = AI_GENERATE_EMBEDDINGS(@searchText USE MODEL my_embedding_model);

 SELECT TOP 5
     p.Name AS ProductName,
     r.ReviewTitle,
     r.ReviewText,
     r.Rating,
     VECTOR_DISTANCE('cosine', @searchVector, r.ReviewVector) AS Distance
 FROM dbo.ProductReview r
 INNER JOIN SalesLT.Product p ON r.ProductID = p.ProductID
 ORDER BY Distance;
 GO


/*  **************************************************  */

  -- Approximate vector search using VECTOR_SEARCH with DiskANN index
 DECLARE @searchText NVARCHAR(1000) = 'something to keep me visible when riding at night';
 DECLARE @searchVector VECTOR(1536);

 SELECT @searchVector = AI_GENERATE_EMBEDDINGS(@searchText USE MODEL my_embedding_model);

 SELECT
     p.Name AS ProductName,
     r.ReviewTitle,
     r.ReviewText,
     r.Rating,
     pc.Name AS Category,
     vs.distance AS Distance
 FROM VECTOR_SEARCH(
     TABLE = dbo.ProductReview AS r,
     COLUMN = ReviewVector,
     SIMILAR_TO = @searchVector,
     METRIC = 'cosine',
     TOP_N = 5
 ) AS vs
 INNER JOIN SalesLT.Product p 
     ON r.ProductID = p.ProductID
 INNER JOIN SalesLT.ProductCategory pc 
     ON p.ProductCategoryID = pc.ProductCategoryID
 ORDER BY vs.distance;
 GO


-- fixx : CREATE VECTOR INDEX IX_Review_ReviewVector ON dbo.ProductReview(ReviewVector) WITH (METRIC = 'cosine', TYPE = 'DISKANN');

 -- Inspect vector metadata
 SELECT TOP 1
     VECTORPROPERTY(ReviewVector, 'Dimensions') AS VectorDimensions,
     VECTORPROPERTY(ReviewVector, 'BaseType') AS VectorBaseType
 FROM dbo.ProductReview
 WHERE ReviewVector IS NOT NULL;
 GO


 /**  Combine full-text and vector search with hybrid search  **/

  DECLARE @searchText NVARCHAR(1000) = 'durable tires that resist punctures on rough terrain';
 DECLARE @searchVector VECTOR(1536);
 DECLARE @topN INT = 50;
 DECLARE @rrfK INT = 60;

 -- Generate embedding for the search phrase
 SELECT @searchVector = AI_GENERATE_EMBEDDINGS(@searchText USE MODEL my_embedding_model);

 -- Run hybrid search with RRF
 WITH keyword_search AS (
     SELECT TOP(@topN)
         r.ReviewID,
         RANK() OVER (ORDER BY ft.[RANK] DESC) AS keyword_rank
     FROM dbo.ProductReview r
     INNER JOIN FREETEXTTABLE(dbo.ProductReview, (ReviewTitle, ReviewText), @searchText) AS ft
         ON r.ReviewID = ft.[KEY]
 ),
 vector_search AS (
     SELECT TOP(@topN)
         ReviewID,
         RANK() OVER (ORDER BY distance) AS vector_rank
     FROM (
         SELECT 
             r.ReviewID,
             vs.distance
         FROM VECTOR_SEARCH(
             TABLE = dbo.ProductReview AS r,
             COLUMN = ReviewVector,
             SIMILAR_TO = @searchVector,
             METRIC = 'cosine',
             TOP_N = 50
         ) AS vs
     ) AS similar_reviews
 ),
 combined AS (
     SELECT
         COALESCE(ks.ReviewID, vs.ReviewID) AS ReviewID,
         ks.keyword_rank,
         vs.vector_rank,
         COALESCE(1.0 / (@rrfK + ks.keyword_rank), 0.0) +
         COALESCE(1.0 / (@rrfK + vs.vector_rank), 0.0) AS rrf_score
     FROM keyword_search ks
     FULL OUTER JOIN vector_search vs ON ks.ReviewID = vs.ReviewID
 )
 SELECT TOP 10
     p.Name AS ProductName,
     r.ReviewTitle,
     r.ReviewText,
     r.Rating,
     c.keyword_rank,
     c.vector_rank,
     c.rrf_score
 FROM combined c
 INNER JOIN dbo.ProductReview r ON c.ReviewID = r.ReviewID
 INNER JOIN SalesLT.Product p ON r.ProductID = p.ProductID
 ORDER BY c.rrf_score DESC;
 GO



 /** TESTS SECTION  **/

  -- Full-text search only
 SELECT TOP 5
     p.Name AS ProductName,
     r.ReviewTitle,
     r.ReviewText,
     r.Rating,
     ft.[RANK] AS FullTextRank
 FROM dbo.ProductReview r
 INNER JOIN SalesLT.Product p ON r.ProductID = p.ProductID
 INNER JOIN FREETEXTTABLE(dbo.ProductReview, (ReviewTitle, ReviewText), 
     'comfortable bike for long weekend rides with the family') AS ft
     ON r.ReviewID = ft.[KEY]
 ORDER BY ft.[RANK] DESC;
 GO

  -- Vector search only
 DECLARE @searchText NVARCHAR(1000) = 'comfortable bike for long weekend rides with the family';
 DECLARE @searchVector VECTOR(1536);

 SELECT @searchVector = AI_GENERATE_EMBEDDINGS(@searchText USE MODEL my_embedding_model);

 SELECT
     p.Name AS ProductName,
     r.ReviewTitle,
     r.ReviewText,
     r.Rating,
     vs.distance AS Distance
 FROM VECTOR_SEARCH(
     TABLE = dbo.ProductReview AS r,
     COLUMN = ReviewVector,
     SIMILAR_TO = @searchVector,
     METRIC = 'cosine',
     TOP_N = 5
 ) AS vs
 INNER JOIN SalesLT.Product p 
     ON r.ProductID = p.ProductID
 ORDER BY vs.distance;
 GO

  -- Hybrid search with RRF
 DECLARE @searchText NVARCHAR(1000) = 'comfortable bike for long weekend rides with the family';
 DECLARE @searchVector VECTOR(1536);
 DECLARE @topN INT = 50;
 DECLARE @rrfK INT = 60;

 SELECT @searchVector = AI_GENERATE_EMBEDDINGS(@searchText USE MODEL my_embedding_model);

 WITH keyword_search AS (
     SELECT TOP(@topN)
         r.ReviewID,
         RANK() OVER (ORDER BY ft.[RANK] DESC) AS keyword_rank
     FROM dbo.ProductReview r
     INNER JOIN FREETEXTTABLE(dbo.ProductReview, (ReviewTitle, ReviewText), @searchText) AS ft
         ON r.ReviewID = ft.[KEY]
 ),
 vector_search AS (
     SELECT TOP(@topN)
         ReviewID,
         RANK() OVER (ORDER BY distance) AS vector_rank
     FROM (
         SELECT 
             r.ReviewID,
             vs.distance
         FROM VECTOR_SEARCH(
             TABLE = dbo.ProductReview AS r,
             COLUMN = ReviewVector,
             SIMILAR_TO = @searchVector,
             METRIC = 'cosine',
             TOP_N = 50
         ) AS vs
     ) AS similar_reviews
 ),
 combined AS (
     SELECT
         COALESCE(ks.ReviewID, vs.ReviewID) AS ReviewID,
         ks.keyword_rank,
         vs.vector_rank,
         COALESCE(1.0 / (@rrfK + ks.keyword_rank), 0.0) +
         COALESCE(1.0 / (@rrfK + vs.vector_rank), 0.0) AS rrf_score
     FROM keyword_search ks
     FULL OUTER JOIN vector_search vs ON ks.ReviewID = vs.ReviewID
 )
 SELECT TOP 5
     p.Name AS ProductName,
     r.ReviewTitle,
     r.ReviewText,
     r.Rating,
     c.keyword_rank,
     c.vector_rank,
     c.rrf_score
 FROM combined c
 INNER JOIN dbo.ProductReview r ON c.ReviewID = r.ReviewID
 INNER JOIN SalesLT.Product p ON r.ProductID = p.ProductID
 ORDER BY c.rrf_score DESC;
 GO