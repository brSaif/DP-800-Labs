# M9 · Intelligent search

**Exam domain:** D3 Implement AI (25-30%)

> Runs on **Azure SQL Database (free offer)**: it needs Entra ID / managed identity / AI models. Create one serverless DB `dp800-ai` with Entra-only auth and use it for every Azure lab.

> Full-text search isn't included in the standard Linux container image. That's why this module runs on Azure SQL Database, where full-text is built in.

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
- [ ] **M9-02** · Sat Dec 12 · [`02-vector.sql`](02-vector.sql) ([solution](02-vector.solution.sql)) · Vector search: ENN and ANN
- [ ] **M9-03** · Sat Dec 12 · [`03-hybrid-rrf.sql`](03-hybrid-rrf.sql) ([solution](03-hybrid-rrf.solution.sql)) · Hybrid search with RRF
- [ ] **M9-04** · Tue Dec 15 · [`04-ann-vs-enn-benchmark.md`](04-ann-vs-enn-benchmark.md) ([solution](04-ann-vs-enn-benchmark.solution.md)) · Evaluating vector and hybrid performance

## Done with this module when

- [ ] Every task in each lab is completed and its verification evidence is recorded
- [ ] [`cheatsheets/09-intelligent-search.md`](../cheatsheets/09-intelligent-search.md) is filled in
- [ ] 10+ cards in [`flashcards/09-intelligent-search.csv`](../flashcards/09-intelligent-search.csv)
