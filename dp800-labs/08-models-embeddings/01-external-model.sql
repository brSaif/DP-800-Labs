-- Table of contents
-- Initial Setup
-- Task 1 - Deploy models and grant identity access
-- Task 2 - Register the model
-- Task 3 - Verify embeddings
-- Task 4 - Evaluate model suitability

-- Initial Setup
-- External models
-- Azure SQL dp800-ai; Azure AI Foundry resource and permission to configure managed identity.
-- Run tasks in order. Keep supporting queries and observed results under each task.

-- Task 1 - Deploy models and grant identity access
-- Deploy text-embedding-3-small as dp800-embeddings and a structured-output-capable chat model as
-- dp800-chat. Enable SQL logical server managed identity and grant Cognitive Services OpenAI User on the
-- model resource.


-- Record verification results here.

-- Task 2 - Register the model
-- Create the managed-identity database-scoped credential for the resource and the external embedding
-- model Dp800Embeddings pointing at deployment dp800-embeddings. Keep environment-specific endpoint
-- values configurable.


-- Record verification results here.

-- Task 3 - Verify embeddings
-- Generate an embedding for 'hello'; return the vector and its dimension count, expecting 1536.


-- Record verification results here.

-- Task 4 - Evaluate model suitability
-- Document embedding dimensions, storage, recall across target languages, modalities, maximum input,
-- latency and cost; for chat also assess grounded quality and structured-output support.


-- Record verification results here.
