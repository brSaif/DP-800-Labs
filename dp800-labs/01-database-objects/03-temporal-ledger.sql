-- Table of contents
-- Initial Setup
-- Task 1 - Enable product history
-- Task 2 - Produce price history reports
-- Task 3 - Create payment ledgers
-- Task 4 - Verify ledger integrity

-- Initial Setup
-- Temporal and ledger tables
-- Dp800Lab; complete M1-01 first; run price changes in autocommit.
-- Run tasks in order. Keep supporting queries and observed results under each task.
USE Dp800Lab;
GO

-- Task 1 - Enable product history
-- Convert sales.Product to a system-versioned temporal table with hidden UTC validity columns ValidFrom
-- and ValidTo, sales.ProductHistory as history table and 12-month retention.


-- Record verification results here.

-- Task 2 - Produce price history reports
-- Capture the time before changing BELL-01 to 14.00 and then 14.50 in distinct transactions. Return SKU
-- and price as of the original timestamp; return SKU, price and validity interval for versions
-- overlapping the experiment and for all versions, ordered by ValidFrom. Also report the price yesterday
-- at 10:00 UTC and explain an empty result when history predates tracking.


-- Record verification results here.

-- Task 3 - Create payment ledgers
-- Create sales.PaymentAudit and sales.PaymentBalance, both with unique PaymentId and required Amount.
-- Make the former append-only, the latter updatable with sales.PaymentBalanceHistory and
-- sales.PaymentBalanceLedger. Insert payment 1 for 25 into both, then change balance to 30.


-- Record verification results here.

-- Task 4 - Verify ledger integrity
-- Enable the isolation prerequisite for verification. Attempt to update the append-only payment and
-- record the rejection. Generate a digest, return it for separate immutable storage, and verify the
-- database against it. Explain why externally retained digests matter.


-- Record verification results here.
