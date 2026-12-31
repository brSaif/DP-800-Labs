# M9 · Intelligent search

**Exam domain:** D3 Implement AI (25-30%)

## Table of contents

- [Azure SQL and Azure OpenAI](#azure-sql-and-azure-openai)
- [Local SQL Server and Gemini](#local-sql-server-and-gemini)
- [Skills measured](#skills-measured-official-outline)
- [Labs](#labs)
- [Module completion](#done-with-this-module-when)

## Azure SQL and Azure OpenAI

Connect to `dp800-ai` after the Azure M8 labs. Use the existing Azure vector-index and benchmark solutions with the latest `TOP ... WITH APPROXIMATE` syntax and iterative filtering.

## Local SQL Server and Gemini

Connect to `Dp800AiLocal` after the [local M8 setup](../08-models-embeddings/README.md#local-sql-server-and-gemini). SQL Server 2025 supports full-text search, exact vector retrieval and preview DiskANN; all use the same Gemini-generated vectors. Check `SELECT FULLTEXTSERVICEPROPERTY('IsFullTextInstalled')` and verify it returns 1 before M9-01. Full-text is available on a Windows installation with the Full-Text Search feature. The standard Linux SQL Server container does not include that component; add the compatible `mssql-server-fts` package to the image if using Docker for this module. [SQL Server full-text search on Linux](https://learn.microsoft.com/sql/linux/install-upgrade/setup-full-text-search?view=sql-server-ver17)

Run M9-01 and M9-03 using the shared solutions. For M9-02 and M9-04, use the explicitly labeled local solutions. The SQL Server 2025 earlier vector-index implementation uses `VECTOR_SEARCH(..., TOP_N = n)` and post-filtering. The local benchmark compares ordinary post-filtering against oversampling 50 candidates before applying the Bags filter. This demonstrates the limitation of the earlier index version without requiring Azure.

Ensure the local M8-03 Agent job is disabled and all pending vectors have been refreshed before creating the vector index. The older index makes the indexed table read-only. To update product vectors later, drop `IX_Product_Embedding`, refresh, then recreate it. Keep the index for M9-04 benchmarks. [Vector index version and limitations](https://learn.microsoft.com/sql/t-sql/statements/create-vector-index-transact-sql)

## Skills measured (official outline)

- Choose from full-text, semantic vector and hybrid search
- Implement full-text search
- Vector data type, vector indexes and size
- VECTOR_NORMALIZE, VECTOR_DISTANCE, VECTORPROPERTY, VECTOR_SEARCH
- ANN vs ENN
- Vector index types and metrics
- Vector search, hybrid search, reciprocal rank fusion (RRF)
- Evaluate performance of vector and hybrid search

## Labs

- [ ] **M9-01** · Sat Dec 12 · [`01-fulltext.sql`](01-fulltext.sql) ([solution](01-fulltext.solution.sql)) · Full-text search
- [ ] **M9-02** · Sat Dec 12 · [`02-vector.sql`](02-vector.sql) ([Azure solution](02-vector.solution.sql), [local solution](02-vector.local.solution.sql)) · Vector search: ENN and ANN
- [ ] **M9-03** · Sat Dec 12 · [`03-hybrid-rrf.sql`](03-hybrid-rrf.sql) ([solution](03-hybrid-rrf.solution.sql)) · Hybrid search with RRF
- [ ] **M9-04** · Tue Dec 15 · [`04-ann-vs-enn-benchmark.md`](04-ann-vs-enn-benchmark.md) ([Azure solution](04-ann-vs-enn-benchmark.solution.md), [local solution](04-ann-vs-enn-benchmark.local.solution.md)) · Evaluating vector and hybrid performance

## Done with this module when

- [ ] Every task in each lab is completed and its verification evidence is recorded
- [ ] [`cheatsheets/09-intelligent-search.md`](../cheatsheets/09-intelligent-search.md) is filled in
- [ ] 10+ cards in [`flashcards/09-intelligent-search.csv`](../flashcards/09-intelligent-search.csv)
