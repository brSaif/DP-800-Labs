-- Table of contents
-- Initial Setup
-- Task 1 - Create order payloads
-- Task 2 - Index customer lookup
-- Task 3 - Expand order items
-- Task 4 - Update status
-- Task 5 - Return nested customer reports

-- Initial Setup
-- JSON storage, indexing and reporting
-- Dp800Lab on an engine supporting native JSON and JSON_CONTAINS.
-- Run tasks in order. Keep supporting queries and observed results under each task.
USE Dp800Lab;
GO

-- Task 1 - Create order payloads
-- Create sales.OrderPayload with unique PayloadId, required native JSON Payload
-- and a computed CustomerId extracted as a typed numeric value from $.customerId.
-- Insert 50 payloads with IDs 1–50. Each documents a distinct order (5001–5050).
-- Assign customers cyclically from 1000 to 1011. Each payload must contain:
--   customerId: numeric ID of the customer
--   orderId: numeric ID of the order
--   status: initially "new"
--   items: array of two objects, each containing sku and qty
--             BELL-01, quantity cycling 1–3
--             BAG-01, quantity 1
-- Preserve all 50 payloads for the remaining reports.


-- Record verification results here.

-- Task 2 - Index customer lookup
-- Customer support needs PayloadId and CustomerId for customer 1003. Create an index supporting this
-- report and demonstrate a seek in the actual plan.


-- Record verification results here.

-- Task 3 - Expand order items
-- Return one row per item with PayloadId, Sku and Quantity, ordered by payload and SKU. Verify 100 rows.


-- Record verification results here.

-- Task 4 - Update status
-- Change payload 1 status to shipped without replacing unrelated JSON properties.


-- Record verification results here.

-- Task 5 - Return nested customer reports
-- For orders containing BELL-01, return CustomerId and one JSON object per customer with customerId and
-- orders array (id, status, items); preserve items as an array, order orders by PayloadId and customers
-- by CustomerId. Explain scalar versus object/array extraction.


-- Record verification results here.
