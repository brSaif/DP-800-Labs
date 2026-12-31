-- Table of contents
-- Initial Setup
-- Task 1 - Create full-text index
-- Task 2 - Run catalog search reports

-- Initial Setup
-- M9-01 shared solution. Connect to dp800-ai or Dp800AiLocal after M8-02 creates sales.Product.

-- Task 1 - Create full-text index
CREATE FULLTEXT CATALOG Dp800Catalog AS DEFAULT;
CREATE FULLTEXT INDEX ON sales.Product (Name LANGUAGE 1033, Description LANGUAGE 1033)
    KEY INDEX PK_Product ON Dp800Catalog WITH CHANGE_TRACKING AUTO;
GO
-- Initial population is asynchronous. Wait for all rows to be indexed before testing.
DECLARE @ExpectedItems int = (SELECT COUNT(*) FROM sales.Product);
DECLARE @Deadline datetime2 = DATEADD(minute, 2, SYSUTCDATETIME());
WHILE COALESCE(CONVERT(int, OBJECTPROPERTYEX(OBJECT_ID(N'sales.Product'), 'TableFulltextPopulateStatus')), -1) <> 0
   OR COALESCE(CONVERT(int, OBJECTPROPERTYEX(OBJECT_ID(N'sales.Product'), 'TableFulltextItemCount')), -1) <> @ExpectedItems
BEGIN
    IF SYSUTCDATETIME() >= @Deadline
        THROW 50042, 'Full-text population did not finish. Inspect population and indexing errors.', 1;
    WAITFOR DELAY '00:00:02';
END;
-- https://learn.microsoft.com/sql/t-sql/functions/fulltextcatalogproperty-transact-sql
SELECT OBJECTPROPERTYEX(OBJECT_ID(N'sales.Product'), 'TableFulltextPopulateStatus') AS PopulateStatus,
       OBJECTPROPERTYEX(OBJECT_ID(N'sales.Product'), 'TableFulltextItemCount') AS IndexedItems;


-- Task 2 - Run catalog search reports
SELECT ProductId, Name FROM sales.Product WHERE CONTAINS((Name, Description), N'"recharg*"')
ORDER BY ProductId;
SELECT ProductId, Name FROM sales.Product WHERE CONTAINS((Name, Description), N'NEAR((repair, tools), 4, TRUE)')
ORDER BY ProductId;
SELECT ProductId, Name FROM sales.Product WHERE FREETEXT((Name, Description), N'bike lamp for night riding')
ORDER BY ProductId;

-- Compare exact phrase/prefix matches for three catalog questions.
DECLARE @Questions TABLE (Id int PRIMARY KEY, Question nvarchar(100), SearchTerm nvarchar(100));
INSERT @Questions VALUES
    (1,N'Which saddle bags are waterproof?',N'"waterproof" AND "saddle bag"'),
    (2,N'Which lights recharge over USB?',N'"USB" AND "recharg*"'),
    (3,N'Which pumps fit Presta?',N'"pump*" AND "Presta"');

DECLARE @Id int = 1, @Term nvarchar(100);
WHILE @Id <= 3
BEGIN
    SELECT @Term = SearchTerm FROM @Questions WHERE Id = @Id;
    SELECT TOP (10) q.Question, p.ProductId, p.Name, f.[RANK] AS FullTextRank
    FROM CONTAINSTABLE(sales.Product, (Name, Description), @Term) AS f
    JOIN sales.Product AS p ON p.ProductId = f.[KEY]
    JOIN @Questions AS q ON q.Id = @Id
    ORDER BY f.[RANK] DESC, p.ProductId;
    SET @Id += 1;
END;
