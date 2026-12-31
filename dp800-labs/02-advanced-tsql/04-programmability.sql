-- Table of contents
-- Initial Setup
-- Task 1 - Create an indexed sales view
-- Task 2 - Create a scalar line-total function
-- Task 3 - Compare table-valued functions
-- Task 4 - Implement order placement
-- Task 5 - Implement and verify audit triggers
-- Task 6 - Prove atomic rollback

-- Initial Setup
-- Views, functions, procedures, triggers and transactions
-- Dp800Lab after M1-01; enable actual plans.
-- Run tasks in order. Keep supporting queries and observed results under each task.
USE Dp800Lab;
GO

-- Task 1 - Create an indexed sales view
-- Create schema-bound sales.vProductSales returning ProductId, line count and revenue (Quantity ×
-- UnitPrice), one row per product. Index uniquely by ProductId; explain indexed-view requirements.


-- Record verification results here.

-- Task 2 - Create a scalar line-total function
-- Create sales.LineTotal accepting quantity and unit price, returning their product; report
-- inlineability and use it to report OrderId, LineNumber and LineTotal.


-- Record verification results here.

-- Task 3 - Compare table-valued functions
-- Create sales.OrderLinesInline and sales.OrderLinesMulti, each accepting OrderId and returning
-- LineNumber, ProductId and LineTotal. Run both for order 1 and compare actual plan estimates and
-- materialization.


-- Record verification results here.

-- Task 4 - Implement order placement
-- Create sales.usp_PlaceOrder accepting CustomerId, ProductId, Quantity and returning OrderId via
-- OUTPUT. Insert an order and one line with price taken from Product. Reject nonpositive/null quantity
-- and unknown products with error 50001. Use explicit transaction, XACT_ABORT, TRY/CATCH, XACT_STATE,
-- rollback and THROW. Preserve caller transaction ownership; return ID on success.


-- Record verification results here.

-- Task 5 - Implement and verify audit triggers
-- Create sales.OrderAudit with AuditId (generated key), OrderId, ActionName, OldCustomerId (nullable),
-- NewCustomerId and ChangedAt (UTC default). An AFTER INSERT/UPDATE
-- trigger must record one row per actual change, including multirow operations and ignoring unchanged
-- updates. Create sales.vProductPrice (ProductId, ListPrice) with INSTEAD OF UPDATE trigger applying
-- price changes and protecting product IDs. Set product 1 price to 16 in a transaction, verify, then roll back; place a valid order
-- then perform a no-op update and verify one audit row.


-- Record verification results here.

-- Task 6 - Prove atomic rollback
-- Record counts of orders, lines and audit rows. Call the procedure with valid customer/quantity but
-- nonexistent product so it fails after header insertion. Verify error 50001 and all counts unchanged.


-- Record verification results here.
