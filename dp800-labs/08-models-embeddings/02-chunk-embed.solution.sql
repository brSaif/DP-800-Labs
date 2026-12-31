-- Table of contents
-- Initial Setup
-- Task 1 - Create product fixture and embedding column
-- Task 2 - Generate product embeddings in batches
-- Task 3 - Create and embed document chunks

-- Initial Setup
-- M8-02 shared solution. Connect to dp800-ai (Azure) or Dp800AiLocal (SQL Server)
-- after the selected M8-01 solution. This AI fixture is independent of Dp800Lab.

-- Task 1 - Create product fixture and embedding column
IF SCHEMA_ID(N'sales') IS NULL EXEC(N'CREATE SCHEMA sales AUTHORIZATION dbo;');
GO
IF OBJECT_ID(N'sales.Product', N'U') IS NULL
BEGIN
    CREATE TABLE sales.Product
    (
        ProductId int IDENTITY CONSTRAINT PK_Product PRIMARY KEY CLUSTERED,
        Name nvarchar(120) NOT NULL,
        Description nvarchar(1800) NOT NULL,
        Category nvarchar(50) NOT NULL,
        ListPrice decimal(19,4) NOT NULL,
        SourceVersion rowversion NOT NULL
    );

    -- 120 synthetic products. The later DiskANN lab requires at least 100 vectors.
    INSERT sales.Product (Name, Description, Category, ListPrice)
    SELECT CONCAT(p.Name, N' ', v.Variant, N' ', s.value),
           CONCAT(p.Description, N' ', v.Detail, N' Variant ', s.value, N'.'),
           p.Category, p.BasePrice + s.value
    FROM (VALUES
        (N'Waterproof saddle bag', N'Roll-top bicycle storage keeps tools dry in heavy rain.', N'Bags', 30.00),
        (N'Compact frame bag', N'Fits beside a bottle cage and holds repair tools.', N'Bags', 22.00),
        (N'USB rear light', N'Rechargeable red bike light with a seatpost mount.', N'Lights', 16.00),
        (N'Headlight', N'USB rechargeable headlight for night cycling.', N'Lights', 28.00),
        (N'Touring helmet', N'Vented adjustable helmet for long rides.', N'Safety', 40.00),
        (N'Floor tire pump', N'Presta and Schrader head with a pressure gauge.', N'Tools', 20.00)
    ) AS p(Name, Description, Category, BasePrice)
    CROSS JOIN (VALUES
        (N'Standard', N'For everyday commuting.'),
        (N'Pro', N'For regular touring and outdoor use.')
    ) AS v(Variant, Detail)
    CROSS JOIN GENERATE_SERIES(1, 10) AS s;
END;
IF COL_LENGTH(N'sales.Product', N'Embedding') IS NULL
    ALTER TABLE sales.Product ADD Embedding vector(1536) NULL;
GO


-- Task 2 - Generate product embeddings in batches
-- Name, description and category carry stable meaning. Use price as a numeric
-- predicate. Excluding price also avoids regenerating vectors for price changes.
-- Each iteration stages up to 20 rows and commits independently. A rerun skips
-- existing vectors. A version check avoids saving a vector over a changed row.
DECLARE @AfterId int = 0;
DECLARE @Batch TABLE (ProductId int PRIMARY KEY, SourceVersion binary(8), InputText nvarchar(2000));
WHILE 1 = 1
BEGIN
    DELETE FROM @Batch;
    INSERT @Batch (ProductId, SourceVersion, InputText)
    SELECT TOP (20) ProductId, SourceVersion, CONCAT(Name, N'. ', Description, N' Category: ', Category)
    FROM sales.Product WHERE ProductId > @AfterId AND Embedding IS NULL ORDER BY ProductId;
    IF @@ROWCOUNT = 0 BREAK;

    UPDATE p
    SET Embedding = AI_GENERATE_EMBEDDINGS(b.InputText USE MODEL Dp800Embeddings)
    FROM sales.Product AS p JOIN @Batch AS b ON b.ProductId = p.ProductId
    WHERE p.SourceVersion = b.SourceVersion AND p.Embedding IS NULL;
    SELECT @AfterId = MAX(ProductId) FROM @Batch;

    -- Pace external calls. On throttling, let the quota cool down and rerun.
    WAITFOR DELAY '00:00:01';
END;
GO


-- Task 3 - Create and embed document chunks
IF OBJECT_ID(N'sales.ProductDoc', N'U') IS NULL
BEGIN
    CREATE TABLE sales.ProductDoc
    (
        DocId int NOT NULL CONSTRAINT PK_ProductDoc PRIMARY KEY,
        ProductId int NOT NULL REFERENCES sales.Product(ProductId),
        Body nvarchar(max) NOT NULL
    );
END;
GO
IF NOT EXISTS (SELECT 1 FROM sales.ProductDoc WHERE DocId = 1)
BEGIN
    INSERT sales.ProductDoc (DocId, ProductId, Body)
    SELECT 1, MIN(ProductId),
           REPLICATE(CONVERT(nvarchar(max), N'Fit the saddle rails before tightening the straps. '
                   + N'Roll the bag opening three times to seal it. Wipe the bag after wet rides. '), 9)
    FROM sales.Product WHERE Name LIKE N'Waterproof saddle bag%';
END;
GO

IF OBJECT_ID(N'sales.ProductDocChunk', N'U') IS NULL
BEGIN
    CREATE TABLE sales.ProductDocChunk
    (
        ChunkId int IDENTITY CONSTRAINT PK_ProductDocChunk PRIMARY KEY,
        DocId int NOT NULL REFERENCES sales.ProductDoc(DocId),
        ChunkOrder bigint NOT NULL,
        ChunkText nvarchar(1000) NOT NULL,
        Embedding vector(1536) NULL,
        CONSTRAINT UQ_ProductDocChunk_Ordinal UNIQUE (DocId, ChunkOrder)
    );
END;
GO

-- FIXED uses characters. OVERLAP is a percentage, so 15 is about 45 characters.
INSERT sales.ProductDocChunk (DocId, ChunkOrder, ChunkText)
SELECT d.DocId, c.chunk_order, c.chunk
FROM sales.ProductDoc AS d
CROSS APPLY AI_GENERATE_CHUNKS(SOURCE = d.Body, CHUNK_TYPE = FIXED, CHUNK_SIZE = 300, OVERLAP = 15) AS c
WHERE NOT EXISTS
(
    SELECT 1 FROM sales.ProductDocChunk AS existing
    WHERE existing.DocId = d.DocId AND existing.ChunkOrder = c.chunk_order
);

UPDATE c SET Embedding = AI_GENERATE_EMBEDDINGS(c.ChunkText USE MODEL Dp800Embeddings)
FROM sales.ProductDocChunk AS c WHERE c.Embedding IS NULL;

SELECT COUNT(*) AS Products, COUNT(CASE WHEN Embedding IS NULL THEN 1 END) AS MissingProductEmbeddings
FROM sales.Product;
SELECT COUNT(*) AS Chunks, COUNT(CASE WHEN Embedding IS NULL THEN 1 END) AS MissingChunkEmbeddings
FROM sales.ProductDocChunk;
-- Expect both missing counts to be zero. Document edits need a separate re-chunking policy.
