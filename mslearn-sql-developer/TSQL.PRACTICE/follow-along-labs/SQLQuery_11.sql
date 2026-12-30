 /* Retrieve data using vector search and format it as JSON context */
 
 -- Convert a question to an embedding and find the closest matching reviews
 DECLARE @userQuestion NVARCHAR(1000) = 'What mountain bike can handle really technical rocky trails?';
 DECLARE @questionVector VECTOR(1536);

 -- Generate embedding for the question
 SELECT @questionVector = AI_GENERATE_EMBEDDINGS(@userQuestion USE MODEL my_embedding_model);

 -- Find the top 5 most relevant reviews using ANN vector search
 SELECT
     p.Name AS ProductName,
     p.ListPrice,
     pc.Name AS Category,
     r.Rating,
     r.ReviewTitle,
     r.ReviewText,
     vs.distance AS Distance
 FROM VECTOR_SEARCH(
     TABLE = dbo.ProductReview AS r,
     COLUMN = ReviewVector,
     SIMILAR_TO = @questionVector,
     METRIC = 'cosine',
     TOP_N = 5
 ) AS vs
 INNER JOIN SalesLT.Product p 
     ON r.ProductID = p.ProductID
 INNER JOIN SalesLT.ProductCategory pc 
     ON p.ProductCategoryID = pc.ProductCategoryID
 FOR JSON PATH;
 GO

 /* Build an augmented prompt with database context */

CREATE DATABASE SCOPED CREDENTIAL [https://generativelanguage.googleapis.com/v1beta/openai]
WITH IDENTITY = 'HTTPEndpointHeaders',
     SECRET = '{"Authorization": "Bearer PICK_YOUR_OWN_GOOGLE_SECRET"}';
GO


SELECT name, credential_identity
FROM sys.database_scoped_credentials;
GO


 DECLARE @userQuestion NVARCHAR(1000) = N'Which tires last the longest and resist punctures?';
DECLARE @questionVector VECTOR(1536);
DECLARE @context NVARCHAR(MAX);
DECLARE @payload NVARCHAR(MAX);
DECLARE @response NVARCHAR(MAX);
DECLARE @returnValue INT;

-- Step 1: Convert the question to an embedding via your Gemini external model
SELECT @questionVector = AI_GENERATE_EMBEDDINGS(@userQuestion USE MODEL my_embedding_model);

-- Step 2: Retrieve relevant reviews using vector search
-- Note: If your SQL Server 2025 build rejects TOP_N inside VECTOR_SEARCH,
-- use SELECT TOP (5) WITH APPROXIMATE without TOP_N inside VECTOR_SEARCH.
SET @context = (
    SELECT
        p.Name AS ProductName,
        p.ListPrice,
        pc.Name AS Category,
        r.Rating,
        r.ReviewTitle,
        r.ReviewText
    FROM VECTOR_SEARCH(
        TABLE = dbo.ProductReview AS r,
        COLUMN = ReviewVector,
        SIMILAR_TO = @questionVector,
        METRIC = 'cosine',
        TOP_N = 5
    ) AS vs
    INNER JOIN SalesLT.Product AS p
        ON r.ProductID = p.ProductID
    INNER JOIN SalesLT.ProductCategory AS pc
        ON p.ProductCategoryID = pc.ProductCategoryID
    FOR JSON PATH
);

-- Step 3: Build augmented prompt with Gemini model ID
SET @payload = JSON_OBJECT(
    'model': 'gemini-3.5-flash-lite',
    'messages': JSON_ARRAY(
        JSON_OBJECT(
            'role': 'system',
            'content': 'You are an Adventure Works product assistant. Answer questions using only the provided product reviews and data. Mention specific customer experiences from the reviews when relevant. Be concise and helpful. If the data does not contain enough information, say so.'
        ),
        JSON_OBJECT(
            'role': 'user',
            'content': 'Product reviews: ' + ISNULL(@context, '[]') + CHAR(10) + CHAR(10) + 'Customer question: ' + @userQuestion
        )
    ),
    'max_tokens': CAST(500 AS INT),
    'temperature': 0.5
);

-- Step 4: Call Gemini via its OpenAI-compatible endpoint
EXECUTE @returnValue = sp_invoke_external_rest_endpoint
    @url = N'https://generativelanguage.googleapis.com/v1beta/openai/chat/completions',
    @method = 'POST',
    @payload = @payload,
    @credential = [https://generativelanguage.googleapis.com/v1beta/openai],
    @response = @response OUTPUT;

-- Step 5: Extract and display the answer
IF @returnValue = 0
BEGIN
    DECLARE @answer NVARCHAR(MAX);
    SET @answer = JSON_VALUE(@response, '$.result.choices[0].message.content');
    SELECT @answer AS AssistantResponse;
END
ELSE
BEGIN
    SELECT
        @returnValue AS HttpStatus,
        JSON_VALUE(@response, '$.response.status.http.description') AS ErrorDescription,
        @response AS RawResponse;
END
GO


/* CREATE RAG STORED PROCEDURE */

 CREATE OR ALTER PROCEDURE dbo.AskProductQuestion
     @Question NVARCHAR(1000),
     @Answer NVARCHAR(MAX) OUTPUT
 AS
 BEGIN
     SET NOCOUNT ON;

     DECLARE @questionVector VECTOR(1536);
     DECLARE @context NVARCHAR(MAX);
     DECLARE @payload NVARCHAR(MAX);
     DECLARE @response NVARCHAR(MAX);
     DECLARE @returnValue INT;

     -- Step 1: Convert the question to an embedding
     SELECT @questionVector = AI_GENERATE_EMBEDDINGS(@Question USE MODEL my_embedding_model);

     -- Step 2: Retrieve relevant reviews using ANN vector search
     SET @context = (
         SELECT
             p.Name AS ProductName,
             p.ListPrice,
             pc.Name AS Category,
             r.Rating,
             r.ReviewTitle,
             r.ReviewText
         FROM VECTOR_SEARCH(
             TABLE = dbo.ProductReview AS r,
             COLUMN = ReviewVector,
             SIMILAR_TO = @questionVector,
             METRIC = 'cosine',
             TOP_N = 5
         ) AS vs
         INNER JOIN SalesLT.Product p 
             ON r.ProductID = p.ProductID
         INNER JOIN SalesLT.ProductCategory pc 
             ON p.ProductCategoryID = pc.ProductCategoryID
         FOR JSON PATH
     );

     -- Check if context was retrieved
     IF @context IS NULL
     BEGIN
         SET @Answer = 'No reviews found matching your query. Please try a different question.';
         RETURN;
     END

     -- Step 3: Build the augmented prompt
     SET @payload = JSON_OBJECT(
        'model': 'gemini-3.5-flash-lite',
         'messages': JSON_ARRAY(
             JSON_OBJECT(
                 'role': 'system', 
                 'content': 'You are an Adventure Works product assistant. Follow these rules:
                            1. Answer only using the provided product reviews and data
                            2. Reference specific customer experiences from the reviews when relevant
                            3. Include star ratings to help the customer assess product quality
                            4. Keep responses under 150 words
                            5. Suggest related products when relevant'
             ),
             JSON_OBJECT(
                 'role': 'user', 
                 'content': 'Product reviews: ' + @context + CHAR(10) + CHAR(10) + 'Customer question: ' + @Question
             )
         ),
         'max_tokens': CAST(500 AS INT),
         'temperature': 0.5
     );

     -- Step 4: Call the model
    EXECUTE @returnValue = sp_invoke_external_rest_endpoint
        @url = N'https://generativelanguage.googleapis.com/v1beta/openai/chat/completions',
        @method = 'POST',
        @payload = @payload,
        @credential = [https://generativelanguage.googleapis.com/v1beta/openai],
        @response = @response OUTPUT;

     -- Step 5: Extract the answer or handle errors
     IF @returnValue = 0
         SET @Answer = JSON_VALUE(@response, '$.result.choices[0].message.content');
     ELSE IF @returnValue = 429
         SET @Answer = 'The service is currently busy. Please try again in a moment.';
     ELSE IF @returnValue IN (401, 403)
         SET @Answer = 'Authentication failed. Please check the credential configuration.';
     ELSE
         SET @Answer = 'Unable to process your question at this time. HTTP status: ' + CAST(@returnValue AS NVARCHAR(10));
 END;
 GO



 /* STORED PROCEDURE INVOCATIONS */

 -- valid test 1
  DECLARE @response NVARCHAR(MAX);

 EXEC dbo.AskProductQuestion
     @Question = 'I ride before sunrise and after dark. What lights actually work well?',
     @Answer = @response OUTPUT;

 SELECT @response AS AssistantResponse;
 GO

    -- valid test 2
    DECLARE @response NVARCHAR(MAX);

    EXEC dbo.AskProductQuestion
     @Question = 'How do I keep my bike maintained between shop visits?',
     @Answer = @response OUTPUT;

 SELECT @response AS AssistantResponse;
 GO

-- Valid
 DECLARE @response NVARCHAR(MAX);

 EXEC dbo.AskProductQuestion
     @Question = 'What are the most common problems or complaints people have with their bikes?',
     @Answer = @response OUTPUT;

 SELECT @response AS AssistantResponse;
 GO

  DECLARE @response NVARCHAR(MAX);

 EXEC dbo.AskProductQuestion
     @Question = 'why you answer only in latin languages ?!',
     @Answer = @response OUTPUT;

 SELECT @response AS AssistantResponse;
 GO

--  SELECT
--     p.Name,
--     ft.RANK
-- FROM SalesLT.Product AS p
-- INNER JOIN CONTAINSTABLE(
--     SalesLT.Product,
--     Name,
--     'ISABOUT (frame WEIGHT (.8), wheel WEIGHT (.4), tire WEIGHT (.2))'
-- ) AS ft
--     ON p.ProductID = ft.[KEY]
-- ORDER BY ft.RANK DESC;
