-- Table of contents
-- Initial Setup
-- Task 1 - Define the question and retrieval contract
-- Task 2 - Build the grounded chat request
-- Task 3 - Invoke the chat endpoint
-- Task 4 - Validate and return the answer
-- Task 5 - Verify grounded answers and applicability

-- Initial Setup
-- End-to-end RAG in T-SQL
-- Azure SQL dp800-ai or local SQL Server Dp800AiLocal after M8-01 and M8-02; choose the matching
-- chat endpoint and model supporting structured output.
-- Tasks 1–4 build one procedure definition. Execute the complete definition together before Task 5.

-- Task 1 - Define the question and retrieval contract
-- Create sales.usp_AskProducts with @question; reject blank input. Generate the question embedding and
-- retrieve the five closest embedded document chunks with their chunk ID, product ID, text and cosine
-- distance. When no chunks exist, return insufficient catalog evidence and empty source IDs.


-- Record verification results here.

-- Task 2 - Build the grounded chat request
-- Build JSON messages containing question and retrieved context, with grounding and prompt-injection
-- rules requiring evidence and citations. Request structured JSON with answer string and integer
-- sourceIds array; prohibit additional properties.


-- Record verification results here.

-- Task 3 - Invoke the chat endpoint
-- POST the payload using sp_invoke_external_rest_endpoint. For Azure use dp800-chat and its managed
-- identity credential. For local SQL Server use Gemini's OpenAI-compatible chat endpoint, an API-key
-- credential and a model ID in the JSON payload.
-- Capture the response and reject nonzero status.


-- Record verification results here.

-- Task 4 - Validate and return the answer
-- Extract message content from the result envelope, parse JSON with OPENJSON, validate answer and
-- sourceIds, reject citations outside retrieved chunks. Return Answer and SourceIds and a proof result
-- with ChunkId, ProductId and Evidence ordered by distance. When no IDs are cited return insufficient
-- evidence.


-- Record verification results here.

-- Task 5 - Verify grounded answers and applicability
-- Ask how many times to roll the saddle bag opening and verify three with citations. Ask warranty policy
-- and verify insufficient evidence. Document three grounded RAG uses and one deterministic reporting use
-- better served by SQL.


-- Record verification results here.
