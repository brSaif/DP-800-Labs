-- Table of contents
-- Initial Setup
-- Task 1 - Check regex prerequisites
-- Task 2 - Validate customer email
-- Task 3 - Normalize phone numbers
-- Task 4 - Extract order references
-- Task 5 - Split catalog tags
-- Task 6 - Find duplicate customers

-- Initial Setup
-- M2-03 solution. Run after M1-01 on a SQL Server 2025 build supporting fuzzy strings.
USE Dp800Lab;
GO

-- Task 1 - Check regex prerequisites
SELECT compatibility_level FROM sys.databases WHERE database_id = DB_ID();
-- REGEXP_LIKE, REGEXP_MATCHES and REGEXP_SPLIT_TO_TABLE require level 170.
-- The two TVFs can also be enabled at lower levels with ALLOW_BUILTIN_TVF_IN_ALL_COMPAT_LEVELS.
-- Fuzzy functions are GA in SQL Server 2025 CU11; earlier builds require preview opt-in.
-- If needed: ALTER DATABASE SCOPED CONFIGURATION SET PREVIEW_FEATURES = ON;
-- https://learn.microsoft.com/sql/sql-server/preview-features-faq
-- MATCHES and SPLIT_TO_TABLE are TVFs. REPLACE, SUBSTR, INSTR and COUNT are scalar
-- and are available at lower compatibility levels on supported engines.

-- Task 2 - Validate customer email
IF OBJECT_ID(N'sales.CK_Customer_EmailFormat', N'C') IS NULL
    ALTER TABLE sales.Customer WITH CHECK ADD CONSTRAINT CK_Customer_EmailFormat
        CHECK (REGEXP_LIKE(Email, '^[A-Za-z0-9._%+-]+@[A-Za-z0-9-]+([.][A-Za-z0-9-]+)+$'));
-- This is a lab format check. It doesn't test deliverability.
-- INSERT sales.Customer (CustomerName, Email) VALUES (N'Invalid', 'missing-at.example.test');


-- Task 3 - Normalize phone numbers
-- Lab inputs are US or explicit international numbers. Reject ambiguous digit strings.
WITH Phones AS
(
    SELECT v.Raw, REGEXP_REPLACE(v.Raw, '[^0-9]', '') AS Digits
    FROM (VALUES ('(206) 555-0128'),('1-206-555-0128'),('+44 (20) 7946 0958'),('123')) AS v(Raw)
)
SELECT Raw, CASE
    WHEN LTRIM(Raw) LIKE '+%' THEN
        CASE WHEN REGEXP_LIKE(Digits, '^[1-9][0-9]{7,14}$') THEN CONCAT('+', Digits) END
    WHEN LEN(Digits) = 10 THEN CONCAT('+1', Digits)
    WHEN LEN(Digits) = 11 AND Digits LIKE '1%' THEN CONCAT('+', Digits)
END AS Normalized FROM Phones;


-- Task 4 - Extract order references
DECLARE @Note varchar(100) = 'Ship ORD-31824 next; follow up in 2 days.';
SELECT REGEXP_SUBSTR(@Note, 'ORD-[0-9]+') AS OrderReference,
       REGEXP_INSTR(@Note, 'ORD-[0-9]+') AS StartPosition,
       REGEXP_COUNT(@Note, '[0-9]') AS DigitCount; -- ORD-31824, position 6, 6 digits.

SELECT match_id, start_position, end_position, match_value
FROM REGEXP_MATCHES('Ship ORD-31824 and ORD-702; follow up in 2 days.', 'ORD-[0-9]+')
ORDER BY match_id;

-- Task 5 - Split catalog tags
SELECT s.value AS Tag FROM REGEXP_SPLIT_TO_TABLE('cycling, touring; accessories | winter', '[,;| ]+') AS s
WHERE s.value <> '' ORDER BY s.ordinal;


-- Task 6 - Find duplicate customers
-- Fuzzy functions support Windows and binary collations. Nonbinary SQL_* collations are unsupported.
SELECT p.LeftName, p.RightName,
       EDIT_DISTANCE(p.LeftName COLLATE Latin1_General_100_CI_AS_SC,
                     p.RightName COLLATE Latin1_General_100_CI_AS_SC) AS EditDistance,
       JARO_WINKLER_DISTANCE(p.LeftName COLLATE Latin1_General_100_CI_AS_SC,
                             p.RightName COLLATE Latin1_General_100_CI_AS_SC) AS JaroDistance,
       EDIT_DISTANCE_SIMILARITY(p.LeftName COLLATE Latin1_General_100_CI_AS_SC,
                              p.RightName COLLATE Latin1_General_100_CI_AS_SC) AS EditScore,
       JARO_WINKLER_SIMILARITY(p.LeftName COLLATE Latin1_General_100_CI_AS_SC,
                              p.RightName COLLATE Latin1_General_100_CI_AS_SC) AS JaroScore
FROM (VALUES (N'Martha',N'Marhta'),(N'Katherine',N'Katharine'),(N'Jon',N'John'),
             (N'Cristina',N'Christina'),(N'Zoe',N'Robert')) AS p(LeftName, RightName);

BEGIN TRANSACTION;
INSERT sales.Customer (CustomerName, Email)
VALUES (N'Martha Lee','martha@example.test'), (N'Marhta Lee','marhta@example.test'),
       (N'Robert Ng','robert@example.test');
-- Compare each pair once. 90 is a high-precision first pass for manual review.
-- Short names and reordered names can require other features or a different threshold.
SELECT a.CustomerId AS CustomerIdA, b.CustomerId AS CustomerIdB, a.CustomerName, b.CustomerName,
       s.EditScore, s.JaroScore
FROM sales.Customer AS a JOIN sales.Customer AS b ON a.CustomerId < b.CustomerId
CROSS APPLY (VALUES (EDIT_DISTANCE_SIMILARITY(LOWER(a.CustomerName COLLATE Latin1_General_100_CI_AS_SC),
                                         LOWER(b.CustomerName COLLATE Latin1_General_100_CI_AS_SC)),
                     JARO_WINKLER_SIMILARITY(LOWER(a.CustomerName COLLATE Latin1_General_100_CI_AS_SC),
                                         LOWER(b.CustomerName COLLATE Latin1_General_100_CI_AS_SC)))) AS s(EditScore, JaroScore)
WHERE s.EditScore >= 90 OR s.JaroScore >= 90 ORDER BY s.JaroScore DESC, a.CustomerId, b.CustomerId;
ROLLBACK;
