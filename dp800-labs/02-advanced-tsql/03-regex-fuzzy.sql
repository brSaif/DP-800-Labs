-- Table of contents
-- Initial Setup
-- Task 1 - Check regex prerequisites
-- Task 2 - Validate customer email
-- Task 3 - Normalize phone numbers
-- Task 4 - Extract order references
-- Task 5 - Split catalog tags
-- Task 6 - Find duplicate customers

-- Initial Setup
-- Regular expressions and fuzzy matching
-- Dp800Lab after M1-01; SQL Server 2025 CU11 or later, or an earlier supported
-- SQL Server 2025 build with fuzzy preview enabled.
-- Run tasks in order. Keep supporting queries and observed results under each task.
USE Dp800Lab;
GO

-- Task 1 - Check regex prerequisites
-- Report compatibility level and identify the regex functions requiring 170 and the table-valued
-- functions.


-- Record verification results here.

-- Task 2 - Validate customer email
-- Add a CHECK constraint to sales.Customer.Email requiring a nonempty local part, @, domain and dotted
-- suffix. Reject missing-at.example.test; explain format versus mail deliverability.


-- Record verification results here.

-- Task 3 - Normalize phone numbers
-- Return Raw and Normalized for (206) 555-0128, 1-206-555-0128, +44 (20) 7946 0958 and 123. Strip
-- punctuation, prefix US ten-digit numbers with +1, preserve explicit valid international numbers and
-- return NULL for invalid ambiguous input.


-- Record verification results here.

-- Task 4 - Extract order references
-- For 'Ship ORD-31824 next; follow up in 2 days.' return order reference, starting position and total
-- digit count using regex functions.
-- For 'Ship ORD-31824 and ORD-702; follow up in 2 days.', return one row per order
-- reference with match ID, start/end positions and matched value using REGEXP_MATCHES.


-- Record verification results here.

-- Task 5 - Split catalog tags
-- Split 'cycling, touring; accessories | winter' on commas, semicolons, pipes and whitespace, returning
-- nonempty tags in source order.


-- Record verification results here.

-- Task 6 - Find duplicate customers
-- Compare edit distance, Jaro-Winkler distance and both similarity scores for Martha/Marhta, Katherine/Katharine, Jon/John,
-- Cristina/Christina and Zoe/Robert. Seed Martha Lee, Marhta Lee and Robert Ng with distinct synthetic
-- emails in a transaction. Report unique candidate ID/name pairs and both scores using a justified
-- threshold; roll back test data.


-- Record verification results here.
