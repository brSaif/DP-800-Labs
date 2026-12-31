USE AdventureWorksLT2025;
GO

 SELECT COUNT(*) AS TotalReviews FROM dbo.ProductReview;
 GO

  -- Create a database master key if one doesn't exist (SQLCMD mode; supply LabMasterKeyPassword securely at runtime).
 IF NOT EXISTS (SELECT * FROM sys.symmetric_keys WHERE name = '##MS_DatabaseMasterKey##')
     CREATE MASTER KEY ENCRYPTION BY PASSWORD = '$(LabMasterKeyPassword)';
 GO

-- CREATE DATABASE SCOPED CREDENTIAL [https://api.openai.com]
-- WITH IDENTITY = 'HTTPEndpointHeaders',
-- SECRET = '{"Authorization": "Bearer ***"}';
-- GO

-- CREATE EXTERNAL MODEL my_embedding_model
-- WITH (
--     LOCATION = 'https://api.openai.com/v1/embeddings',
--     API_FORMAT = 'OpenAI',
--     MODEL_TYPE = EMBEDDINGS,
--     MODEL = 'text-embedding-3-small',
--     CREDENTIAL = [https://api.openai.com]
-- );
-- GO

CREATE DATABASE SCOPED CREDENTIAL [https://generativelanguage.googleapis.com/v1beta/openai/embeddings]
WITH IDENTITY = 'HTTPEndpointHeaders',
SECRET = '{"Authorization": "Bearer PICK_YOUR_OWN_GOOGLE_SECRET"}';
GO

-- DROP EXTERNAL MODEL my_embedding_model;

CREATE EXTERNAL MODEL my_embedding_model
WITH (
    LOCATION = 'https://generativelanguage.googleapis.com/v1beta/openai/embeddings',
    API_FORMAT = 'OpenAI',
    MODEL_TYPE = EMBEDDINGS,
    MODEL = 'gemini-embedding-001',
    CREDENTIAL = [https://generativelanguage.googleapis.com/v1beta/openai/embeddings],
    PARAMETERS = '{"dimensions": 1536}'
);
GO


-- 1. Required once on local SQL Server 2025 (skip if already enabled)
EXECUTE sp_configure 'external rest endpoint enabled', 1;
RECONFIGURE WITH OVERRIDE;
GO

-- 2. Verify model registration metadata
SELECT * FROM sys.external_models WHERE name = 'my_embedding_model';
GO

-- 3. Test a single embedding call against OpenAI
SELECT AI_GENERATE_EMBEDDINGS(
    'Test embedding call from local SQL Server'
    USE MODEL my_embedding_model
) AS TestEmbedding;
GO


-----

 -- Add a vector column to store review text embeddings
 ALTER TABLE dbo.ProductReview
 ADD ReviewVector VECTOR(1536);
 GO


  -- Test embedding generation on a single review
 SELECT TOP 1
     r.ReviewID,
     r.ReviewTitle,
     AI_GENERATE_EMBEDDINGS(
         r.ReviewTitle + ': ' + r.ReviewText
         USE MODEL my_embedding_model
     ) AS TestEmbedding
 FROM dbo.ProductReview r;
 GO


/* GENERATE EMBEDDINGS IN BATCHES  */
 -- Generate embeddings in batches to avoid API rate limits
 DECLARE @batchSize INT = 30;
 DECLARE @rowsUpdated INT = 1;
 DECLARE @retryCount INT;
 DECLARE @maxRetries INT = 3;

 WHILE @rowsUpdated > 0
 BEGIN
     SET @retryCount = 0;

     RETRY:
     BEGIN TRY
         UPDATE TOP (@batchSize) r
         SET r.ReviewVector = AI_GENERATE_EMBEDDINGS(
             p.Name + ' - ' + r.ReviewTitle + ': ' + r.ReviewText
             USE MODEL my_embedding_model)
         FROM dbo.ProductReview r
         INNER JOIN SalesLT.Product p ON r.ProductID = p.ProductID
         WHERE r.ReviewVector IS NULL;

         SET @rowsUpdated = @@ROWCOUNT;

         -- Brief pause between batches to respect API rate limits
         IF @rowsUpdated > 0
             WAITFOR DELAY '00:00:02';
     END TRY
     BEGIN CATCH
         SET @retryCount += 1;
         IF @retryCount <= @maxRetries
         BEGIN
             PRINT 'Rate limited. Retrying in 5 seconds... (Attempt ' 
                 + CAST(@retryCount AS NVARCHAR(10)) + ' of ' 
                 + CAST(@maxRetries AS NVARCHAR(10)) + ')';
             WAITFOR DELAY '00:00:05';
             GOTO RETRY;
         END
         ELSE
             THROW;
     END CATCH
 END
 GO



 -- Verify embedding counts
 SELECT 
     COUNT(*) AS TotalReviews,
     COUNT(ReviewVector) AS ReviewsWithEmbeddings,
     COUNT(*) - COUNT(ReviewVector) AS ReviewsMissingEmbeddings
 FROM dbo.ProductReview;
 GO

  -- Check vector metadata
 SELECT TOP 1
     r.ReviewID,
     r.ReviewTitle,
     VECTORPROPERTY(r.ReviewVector, 'Dimensions') AS VectorDimensions,
     VECTORPROPERTY(r.ReviewVector, 'BaseType') AS VectorBaseType,
     DATALENGTH(r.ReviewVector) AS VectorSizeBytes
 FROM dbo.ProductReview r
 WHERE r.ReviewVector IS NOT NULL;
 GO

  -- View a sample embedding
 SELECT TOP 1
     r.ReviewID,
     r.ReviewTitle,
     LEFT(CAST(r.ReviewVector AS NVARCHAR(MAX)), 200) AS EmbeddingPreview
 FROM dbo.ProductReview r
 WHERE r.ReviewVector IS NOT NULL;
 GO

 /* Validate embeddings with a basic vector search */

  -- Find reviews semantically similar to a question
 DECLARE @searchText NVARCHAR(1000) = 'Which tires last the longest and resist punctures?';
 DECLARE @searchVector VECTOR(1536);

 -- Generate an embedding for the search text
 SELECT @searchVector = AI_GENERATE_EMBEDDINGS(@searchText USE MODEL my_embedding_model);

 -- Find the 5 closest reviews by cosine distance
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

 /* *************** */

  -- Keyword search for comparison
 SELECT TOP 5
     p.Name AS ProductName,
     r.ReviewTitle,
     r.ReviewText,
     r.Rating
 FROM dbo.ProductReview r
 INNER JOIN SalesLT.Product p ON r.ProductID = p.ProductID
 WHERE r.ReviewText LIKE '%puncture%';
 GO

 /* Explore Embedding Maintenance */
  -- Check distance of a specific review before update
 DECLARE @searchVector VECTOR(1536);
 SELECT @searchVector = AI_GENERATE_EMBEDDINGS('warm winter cycling gloves' USE MODEL my_embedding_model);

 SELECT
     r.ReviewID,
     r.ReviewTitle,
     r.ReviewText,
     VECTOR_DISTANCE('cosine', @searchVector, r.ReviewVector) AS DistanceBefore
 FROM dbo.ProductReview r
 WHERE r.ReviewID = 124;
 GO

 --  124	Warm hands well below freezing	Rode through an entire winter with the Full-Finger Gloves and never had cold fingers even at minus 5 degrees with wind chill. The fleece lining is cozy without being bulky and I can still operate my brake levers precisely. Essential cold weather gear.	0.27244019508361816

  -- Change the review text without updating the embedding
 UPDATE dbo.ProductReview
 SET ReviewText = 'These tires are the most puncture-resistant tires I have ever used. Over 3000 miles with zero flats on rough gravel roads.',
     ReviewTitle = N'Indestructible tires'
 WHERE ReviewID = 124;
 GO

 --  124	Indestructible tires	These tires are the most puncture-resistant tires I have ever used. Over 3000 miles with zero flats on rough gravel roads.	0.27244019508361816 	0.27244019508361816=old

  -- Regenerate the embedding to match the updated text
 UPDATE r
 SET r.ReviewVector = AI_GENERATE_EMBEDDINGS(
     p.Name + ' - ' + r.ReviewTitle + ': ' + r.ReviewText
     USE MODEL my_embedding_model)
 FROM dbo.ProductReview r
 INNER JOIN SalesLT.Product p ON r.ProductID = p.ProductID
 WHERE r.ReviewID = 124;
 GO

 -- distance :  0.3457852005958557 	old=0.27244019508361816

  -- Restore the original review text and regenerate the embedding
 UPDATE dbo.ProductReview
 SET ReviewTitle = N'Warm hands well below freezing',
     ReviewText = N'Rode through an entire winter with the Full-Finger Gloves and never had cold fingers even at minus 5 degrees with wind chill. The fleece lining is cozy without being bulky and I can still operate my brake levers precisely. Essential cold weather gear.'
 WHERE ReviewID = 124;
 GO

 -- Regenerate the embedding for the restored text
 UPDATE r
 SET r.ReviewVector = AI_GENERATE_EMBEDDINGS(
     p.Name + ' - ' + r.ReviewTitle + ': ' + r.ReviewText
     USE MODEL my_embedding_model)
 FROM dbo.ProductReview r
 INNER JOIN SalesLT.Product p ON r.ProductID = p.ProductID
 WHERE r.ReviewID = 124;
 GO