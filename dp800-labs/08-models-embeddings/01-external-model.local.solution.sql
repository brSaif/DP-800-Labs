-- Table of contents
-- Initial Setup
-- Task 1 - Configure model access
-- Task 2 - Register the model
-- Task 3 - Verify embeddings
-- Task 4 - Evaluate model suitability

-- Initial Setup
-- Local SQL Server 2025, using SQLCMD mode with GeminiApiKey and LabMasterKeyPassword
-- supplied securely at runtime. See the module README for environment setup.
-- This database is separate from both the transactional labs and Azure's dp800-ai.
USE master;
GO
IF DB_ID(N'Dp800AiLocal') IS NULL CREATE DATABASE Dp800AiLocal;
ALTER DATABASE Dp800AiLocal SET COMPATIBILITY_LEVEL = 170;
GO
USE Dp800AiLocal;
GO
ALTER DATABASE SCOPED CONFIGURATION SET PREVIEW_FEATURES = ON;
GO

-- Task 1 - Configure model access
-- Google hosts the models; use an authorized Gemini API key from Google AI Studio.
-- gemini-embedding-001 supports 1536-dimensional output. The RAG lab uses
-- gemini-3.5-flash-lite and the OpenAI-compatible structured-output API.
-- https://ai.google.dev/gemini-api/docs/openai
IF EXISTS (SELECT 1 FROM sys.configurations
           WHERE name = 'external rest endpoint enabled' AND value_in_use = 0)
BEGIN
    EXEC sys.sp_configure 'external rest endpoint enabled', 1;
    RECONFIGURE WITH OVERRIDE;
END;
GO

-- Task 2 - Register the model
-- SQLCMD variables must come from the local process or SQLCMD session, not source control.
IF NOT EXISTS (SELECT 1 FROM sys.symmetric_keys WHERE name = N'##MS_DatabaseMasterKey##')
    CREATE MASTER KEY ENCRYPTION BY PASSWORD = '$(LabMasterKeyPassword)';
GO
IF NOT EXISTS (SELECT 1 FROM sys.database_scoped_credentials
               WHERE name = N'https://generativelanguage.googleapis.com/v1beta/openai/embeddings')
    CREATE DATABASE SCOPED CREDENTIAL [https://generativelanguage.googleapis.com/v1beta/openai/embeddings]
    WITH IDENTITY = 'HTTPEndpointHeaders', SECRET = '{"Authorization":"Bearer $(GeminiApiKey)"}';
GO
IF NOT EXISTS (SELECT 1 FROM sys.database_scoped_credentials
               WHERE name = N'https://generativelanguage.googleapis.com/v1beta/openai')
    CREATE DATABASE SCOPED CREDENTIAL [https://generativelanguage.googleapis.com/v1beta/openai]
    WITH IDENTITY = 'HTTPEndpointHeaders', SECRET = '{"Authorization":"Bearer $(GeminiApiKey)"}';
GO
IF NOT EXISTS (SELECT 1 FROM sys.external_models WHERE name = N'Dp800Embeddings')
    CREATE EXTERNAL MODEL Dp800Embeddings
    WITH (
        LOCATION = 'https://generativelanguage.googleapis.com/v1beta/openai/embeddings',
        API_FORMAT = 'OpenAI',
        MODEL_TYPE = EMBEDDINGS,
        MODEL = 'gemini-embedding-001',
        CREDENTIAL = [https://generativelanguage.googleapis.com/v1beta/openai/embeddings],
        PARAMETERS = '{"dimensions":1536}'
    );
GO

-- Task 3 - Verify embeddings
DECLARE @Hello vector(1536) = AI_GENERATE_EMBEDDINGS(N'hello' USE MODEL Dp800Embeddings);
SELECT VECTORPROPERTY(@Hello, 'Dimensions') AS Dimensions, @Hello AS Embedding;
-- Expect 1536. Use this same model, dimensions and database for every following lab.
GO

-- Task 4 - Evaluate model suitability
-- gemini-embedding-001 is text-only, and the 1536-dimensional float32 vector
-- has 6144 raw bytes. For cosine retrieval, VECTOR_DISTANCE accounts for magnitudes;
-- normalize vectors explicitly if comparing their dot products.
-- Compare labeled retrieval quality, languages, modality, input limits, cost and latency.
-- Test structured output against the chat endpoint in M10. If changing embedding model,
-- re-embed the entire catalog and document collection before comparing results.
-- https://ai.google.dev/gemini-api/docs/embeddings
