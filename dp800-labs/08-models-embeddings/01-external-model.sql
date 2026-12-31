-- Table of contents
-- Initial Setup
-- Task 1 - Configure model access
-- Task 2 - Register the model
-- Task 3 - Verify embeddings
-- Task 4 - Evaluate model suitability

-- Initial Setup
-- External models
-- Choose Azure SQL dp800-ai or local SQL Server 2025 Dp800AiLocal with Gemini.
-- See the module README for setup and the matching environment-specific solution.
-- Run tasks in order. Keep supporting queries and observed results under each task.

-- Task 1 - Configure model access
-- Azure: deploy text-embedding-3-small as dp800-embeddings and a structured-output chat model as
-- dp800-chat. Enable the SQL logical server managed identity and grant Cognitive Services OpenAI User.
-- Local: create Dp800AiLocal with compatibility level 170; enable required preview features and external
-- REST endpoint invocation. Obtain authorized Gemini API access to gemini-embedding-001 and
-- gemini-3.5-flash-lite without writing the API key into source control.


-- Record verification results here.

-- Task 2 - Register the model
-- Register external embedding model Dp800Embeddings with 1536-dimensional output. Use the Azure
-- managed-identity credential or local database-scoped HTTP header credentials for Gemini embeddings
-- and chat. Keep environment-specific endpoint values and secrets out of source control.


-- Record verification results here.

-- Task 3 - Verify embeddings
-- Generate an embedding for 'hello'; return the vector and its dimension count, expecting 1536.


-- Record verification results here.

-- Task 4 - Evaluate model suitability
-- Document embedding dimensions, storage, recall across target languages, modalities, maximum input,
-- latency and cost; for chat also assess grounded quality and structured-output support.


-- Record verification results here.
