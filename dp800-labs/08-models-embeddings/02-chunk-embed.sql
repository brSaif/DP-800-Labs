-- Table of contents
-- Initial Setup
-- Task 1 - Create product fixture and embedding column
-- Task 2 - Generate product embeddings in batches
-- Task 3 - Create and embed document chunks

-- Initial Setup
-- Product and document embeddings
-- Azure SQL dp800-ai or local SQL Server Dp800AiLocal after the selected M8-01 solution.
-- Run tasks in order. Keep supporting queries and observed results under each task.

-- Task 1 - Create product fixture and embedding column
-- Create sales.Product with ProductId (generated primary key), Name,
-- Description, Category, ListPrice, SourceVersion (changes on every update)
-- and nullable Embedding vector matching Dp800Embeddings dimensions.
-- Require all fields except Embedding.
--
-- Seed six product families (name | description | category | base price).
-- Waterproof saddle bag | Roll-top bicycle storage keeps tools dry in heavy rain. | Bags | 30
-- Compact frame bag | Fits beside a bottle cage and holds repair tools. | Bags | 22
-- USB rear light | Rechargeable red bike light with a seatpost mount. | Lights | 16
-- Headlight | USB rechargeable headlight for night cycling. | Lights | 28
-- Touring helmet | Vented adjustable helmet for long rides. | Safety | 40
-- Floor tire pump | Presta and Schrader head with a pressure gauge. | Tools | 20
--
-- For each family, create Standard and Pro editions, each numbered 1–10.
-- Include edition and number in Name, and append the edition description
-- and variant number to Description. Standard is for everyday commuting;
-- Pro is for regular touring and outdoor use. ListPrice is base price plus
-- the variant number. Expect 120 products. Preserve these fixtures for M9.
-- Embed Name, Description and Category; explain why price remains a numeric filter.


-- Record verification results here.

-- Task 2 - Generate product embeddings in batches
-- Generate missing embeddings in batches of up to 20 using Dp800Embeddings; commit each batch, skip
-- completed rows on rerun and avoid overwriting changed source text. Pace requests and record missing
-- count.


-- Record verification results here.

-- Task 3 - Create and embed document chunks
-- Create sales.ProductDoc (DocId, ProductId, Body) and sales.ProductDocChunk (ChunkId, DocId,
-- ChunkOrder, ChunkText, Embedding), unique document/order pair and valid references. Seed a long saddle
-- bag manual describing rail fitting, rolling opening three times and wiping after wet rides. Chunk at
-- 300 characters with 15% overlap, preserve ordinal, embed missing chunks and avoid duplicates on rerun.
-- Report total and missing counts for products and chunks; missing must be zero.


-- Record verification results here.
