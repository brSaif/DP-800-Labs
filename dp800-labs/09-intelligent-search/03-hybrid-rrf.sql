-- Table of contents
-- Initial Setup
-- Task 1 - Implement hybrid search procedure
-- Task 2 - Compare the retrieval channels

-- Initial Setup
-- Hybrid search with reciprocal rank fusion
-- Azure SQL dp800-ai or local SQL Server Dp800AiLocal after M8-02 and M9-01.
-- Run tasks in order. Keep supporting queries and observed results under each task.

-- Task 1 - Implement hybrid search procedure
-- Create sales.usp_HybridSearch accepting question @q and optional full-text expression; reject empty
-- questions. Retrieve up to 50 lexical matches ordered by descending rank and 50 vector matches ordered
-- by ascending cosine distance; tie-break by ID. Fuse both ranked lists with reciprocal rank fusion
-- k=60, summing scores across channels, treating missing contributions as zero. Return unique ProductId,
-- Name, FullTextPosition, VectorPosition and RrfScore sorted descending by score then ID.


-- Record verification results here.

-- Task 2 - Compare the retrieval channels
-- Run the three M9-01 questions using explicit lexical terms and compare top 10 lexical-only,
-- vector-only and fused results using product relevance and category (Bags, Lights, Tools). Record which
-- approach helps exact terminology or paraphrases.


-- Record verification results here.
