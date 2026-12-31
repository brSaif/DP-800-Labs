# Evaluating vector and hybrid search

## Table of contents

- [Initial Setup](#initial-setup)
- [Task 1 - Benchmark exact and approximate retrieval](#task-1---benchmark-exact-and-approximate-retrieval)
- [Task 2 - Evaluate recall, latency and filtering](#task-2---evaluate-recall-latency-and-filtering)
- [Task 3 - Measure hybrid search performance](#task-3---measure-hybrid-search-performance)

## Initial Setup

Azure SQL dp800-ai or local SQL Server Dp800AiLocal after M9-01, M9-02 and M9-03. Select the matching solution for the vector index version.

Complete the tasks in order and record actual results under each task.

## Task 1 - Benchmark exact and approximate retrieval

Run these 20 queries in order: waterproof saddle bag; bright rear light; Presta floor pump; helmet for long rides; bag that fits around a bottle cage; rechargeable headlamp; cycling storage in rain; bike lamp for commuting; pressure gauge for tires; red seatpost light; carry tools in a bicycle bag; roll-top rain protection; adjustable touring helmet; Schrader pump; front light for night cycling; touring accessory storage; compact frame storage with repair tools; USB charging for cycle lights; bicycle safety at night; dry storage during a storm. Generate each query vector once per run, warm and repeat. Compare exact top 10, approximate top 10, exact Bags-only top 10 and postfilter of unfiltered ANN. On Azure SQL compare iterative filtered ANN. On local SQL Server with an earlier index, instead oversample 50 ANN candidates, filter to Bags and return up to 10. Use identical vectors and cosine metric; record result counts, exact reference count, matching IDs and microseconds for timed searches.

**Verification results**

- [ ] Completed and evidence recorded.

## Task 2 - Evaluate recall, latency and filtering

Compute recall@10 as matching IDs divided by exact result count (filtered reference for filtered searches); report per-query values and mean recall, row count and mean milliseconds by method. Collect representative actual plans separately. Compare filtered exact search with postfiltering and the platform-specific iterative or oversampling strategy; explain ties/short results. Recommend exact or approximate based on measured quality and latency.

**Verification results**

- [ ] Completed and evidence recorded.

## Task 3 - Measure hybrid search performance

Compare full-text, exact vector and `sales.usp_HybridSearch` on the three catalog questions in M9-01. Use the same full-text expressions as M9-03 and return up to 10 products from each method. Label relevant products using the fixture descriptions: waterproof saddle bags for the first question, USB-rechargeable rear lights and headlights for the second, and Presta-compatible floor pumps for the third. Warm each method once, then perform three measured runs per question and record elapsed milliseconds, number returned and relevant products in the top 10. Include question embedding generation in vector and hybrid timings; report the mean end-to-end latency and precision@10 (relevant hits divided by 10) by method. Explain how model inference affects latency and how human relevance differs from recall against ENN.

**Verification results**

- [ ] Completed and evidence recorded.
