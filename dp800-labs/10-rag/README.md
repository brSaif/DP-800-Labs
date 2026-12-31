# M10 · Retrieval-augmented generation (RAG)

**Exam domain:** D3 Implement AI (25-30%)

## Table of contents

- [Azure SQL and Azure OpenAI](#azure-sql-and-azure-openai)
- [Local SQL Server and Gemini](#local-sql-server-and-gemini)
- [Skills measured](#skills-measured-official-outline)
- [Labs](#labs)
- [Module completion](#done-with-this-module-when)

## Azure SQL and Azure OpenAI

Connect to `dp800-ai` after M8 and use the Azure RAG solution, which invokes the Azure OpenAI chat deployment using the managed-identity credential.

## Local SQL Server and Gemini

Connect to `Dp800AiLocal` after the [local M8 setup](../08-models-embeddings/README.md#local-sql-server-and-gemini) and use the local RAG solution. It retrieves and ranks the same document chunks in SQL, sends the grounded prompt to Gemini using the OpenAI-compatible chat completion endpoint and requests the same structured JSON answer and source IDs. `gemini-3.5-flash-lite` is the example chat model. [Gemini structured output](https://ai.google.dev/gemini-api/docs/openai#structured-output)

Only text from the synthetic fixture and the question are sent to Gemini. The model credentials remain in SQL Server. The procedure uses exact vector retrieval over the embedded document chunks so it does not depend on the preview product vector index. This path practices model integration and grounded retrieval without Azure infrastructure.

## Skills measured (official outline)

- Identify use cases for RAG
- Create a prompt with sp_invoke_external_rest_endpoint
- Convert structured data to JSON for the language model
- Send results to the language model
- Extract language model responses

## Labs

- [ ] **M10-01** · Mon Dec 14 · [`usp_AskProducts.sql`](usp_AskProducts.sql) ([Azure solution](usp_AskProducts.solution.sql), [local Gemini solution](usp_AskProducts.local.solution.sql)) · End-to-end RAG in T-SQL

## Done with this module when

- [ ] Every task in each lab is completed and its verification evidence is recorded
- [ ] [`cheatsheets/10-rag.md`](../cheatsheets/10-rag.md) is filled in
- [ ] 10+ cards in [`flashcards/10-rag.csv`](../flashcards/10-rag.csv)
