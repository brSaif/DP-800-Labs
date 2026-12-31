-- Table of contents
-- Initial Setup
-- Task 1 - Prepare tenant and masking data
-- Task 2 - Enforce tenant isolation
-- Task 3 - Configure users and permissions
-- Task 4 - Verify tenant access and ownership chaining
-- Task 5 - Verify analyst masking

-- Initial Setup
-- Row-level security, masking and permissions
-- Dp800Lab after M1-01 and M2-04; administrative session.
-- Run tasks in order. Keep supporting queries and observed results under each task.
USE Dp800Lab;
GO

-- Task 1 - Prepare tenant and masking data
-- Add required TenantId to sales.Order with default 1; create tenant 1 and 2 orders for customer 1. Add
-- Phone and CreditLimit to sales.Customer with synthetic values; prepare Security schema. Add masks to
-- Email, Phone and CreditLimit using email, partial and random masks.


-- Record verification results here.

-- Task 2 - Enforce tenant isolation
-- Create schema-bound inline Security.TenantPredicate using SESSION_CONTEXT('TenantId'); apply filter
-- and insert/update block predicates to sales.Order. Ensure absent tenant context returns no orders.


-- Record verification results here.

-- Task 3 - Configure users and permissions
-- Create LabTenantA, LabTenantB, LabAnalyst and LabSalesApp. A may read and insert orders for own
-- tenant; B may execute sales procedures through the role with no direct order-table access; analyst may
-- read customer columns and unmask Email only. Create sales.usp_ReadTenantOrders returning order and
-- tenant identifiers.


-- Record verification results here.

-- Task 4 - Verify tenant access and ownership chaining
-- Set context 1 and impersonate A; verify only tenant 1 rows and rejected tenant 2 insert. Set context 2
-- and impersonate B; verify procedure shows only tenant 2 and direct read fails. Clear context and
-- revert impersonation.


-- Record verification results here.

-- Task 5 - Verify analyst masking
-- As analyst return CustomerId, Email, Phone and CreditLimit. Verify real email and masked phone/credit
-- limit; explain masking versus encryption.


-- Record verification results here.
