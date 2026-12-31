-- Table of contents
-- Initial Setup
-- Task 1 - Deploy models and grant identity access
-- Task 2 - Register the model
-- Task 3 - Verify embeddings
-- Task 4 - Evaluate model suitability

-- Initial Setup
-- M8-01 solution. Connect directly to the Azure SQL database dp800-ai.

-- Task 1 - Deploy models and grant identity access
-- In Azure AI Foundry, deploy text-embedding-3-small as dp800-embeddings and
-- a supported structured-output chat model such as gpt-4.1-mini as dp800-chat.
-- Enable the Azure SQL logical server's managed identity and grant it
-- Cognitive Services OpenAI User at the Azure OpenAI account.
-- Substitute YOUR-RESOURCE throughout (and deployment/API versions as appropriate).
-- https://learn.microsoft.com/sql/t-sql/statements/create-external-model-transact-sql

-- Task 2 - Register the model
IF NOT EXISTS
(
    SELECT 1 FROM sys.database_scoped_credentials
    WHERE name = N'https://YOUR-RESOURCE.openai.azure.com'
)
    CREATE DATABASE SCOPED CREDENTIAL [https://YOUR-RESOURCE.openai.azure.com]
        WITH IDENTITY = 'Managed Identity',
             SECRET = '{"resourceid":"https://cognitiveservices.azure.com"}';
GO
CREATE EXTERNAL MODEL Dp800Embeddings
WITH
(
    LOCATION = 'https://YOUR-RESOURCE.openai.azure.com/openai/deployments/dp800-embeddings/embeddings?api-version=2024-10-21',
    API_FORMAT = 'Azure OpenAI',
    MODEL_TYPE = EMBEDDINGS,
    MODEL = 'text-embedding-3-small',
    CREDENTIAL = [https://YOUR-RESOURCE.openai.azure.com]
);
GO

-- Task 3 - Verify embeddings
DECLARE @Hello vector(1536) = AI_GENERATE_EMBEDDINGS(N'hello' USE MODEL Dp800Embeddings);
SELECT VECTORPROPERTY(@Hello, 'Dimensions') AS Dimensions, @Hello AS Embedding; -- Expect 1536.


-- Task 4 - Evaluate model suitability
-- For embeddings, measure recall on labeled examples in every target language.
-- Compare vector dimensions/storage, supported input modalities, input limits,
-- request latency, and total ingestion plus query cost. Size chunks within the
-- model's token limit. Keep all indexed and query vectors on the same model version.
-- For chat, test schema conformance, grounded accuracy, multilingual quality,
-- multimodal inputs when needed, maximum context, latency and cost per answer.
-- The chat call and response schema are in 10-rag/usp_AskProducts.solution.sql.
