-- Table of contents
-- Initial Setup
-- Task 1 - Prepare tenant and masking data
-- Task 2 - Enforce tenant isolation
-- Task 3 - Configure users and permissions
-- Task 4 - Verify tenant access and ownership chaining
-- Task 5 - Verify analyst masking

-- Initial Setup
-- M4-02 solution. Run once after M1-01 and M2-04, using an administrative lab session.
USE Dp800Lab;
GO
SET ANSI_NULLS, ANSI_PADDING, ANSI_WARNINGS, ARITHABORT, CONCAT_NULL_YIELDS_NULL, QUOTED_IDENTIFIER ON;
SET NUMERIC_ROUNDABORT OFF;
GO

-- Task 1 - Prepare tenant and masking data
ALTER TABLE sales.[Order] ADD TenantId int NOT NULL CONSTRAINT DF_Order_TenantId DEFAULT (1);
ALTER TABLE sales.Customer ADD
    Phone varchar(24) MASKED WITH (FUNCTION = 'partial(0,"***-***-",4)') NULL,
    CreditLimit decimal(19,4) MASKED WITH (FUNCTION = 'random(1,5000)') NOT NULL
        CONSTRAINT DF_Customer_CreditLimit DEFAULT (1000);
ALTER TABLE sales.Customer ALTER COLUMN Email ADD MASKED WITH (FUNCTION = 'email()');
GO
UPDATE sales.Customer SET Phone = '206-555-0128' WHERE CustomerId = 1;

INSERT sales.[Order] (CustomerId, TenantId) VALUES (1, 1), (1, 2);
IF SCHEMA_ID(N'Security') IS NULL EXEC(N'CREATE SCHEMA Security AUTHORIZATION dbo;');
GO

-- Task 2 - Enforce tenant isolation
CREATE FUNCTION Security.TenantPredicate(@TenantId int)
RETURNS TABLE WITH SCHEMABINDING AS RETURN
(
    SELECT 1 AS Allowed
    WHERE @TenantId = TRY_CONVERT(int, SESSION_CONTEXT(N'TenantId'))
);
GO
CREATE SECURITY POLICY Security.OrderTenantPolicy
    ADD FILTER PREDICATE Security.TenantPredicate(TenantId) ON sales.[Order],
    ADD BLOCK PREDICATE Security.TenantPredicate(TenantId) ON sales.[Order] AFTER INSERT,
    ADD BLOCK PREDICATE Security.TenantPredicate(TenantId) ON sales.[Order] AFTER UPDATE
    WITH (STATE = ON);
GO


-- Task 3 - Configure users and permissions
CREATE USER LabTenantA WITHOUT LOGIN;
CREATE USER LabTenantB WITHOUT LOGIN;
CREATE USER LabAnalyst WITHOUT LOGIN;
CREATE ROLE LabSalesApp;
ALTER ROLE LabSalesApp ADD MEMBER LabTenantB;

GRANT SELECT, INSERT ON OBJECT::sales.[Order] TO LabTenantA;
GRANT SELECT ON OBJECT::sales.Customer TO LabAnalyst;
GRANT UNMASK ON OBJECT::sales.Customer (Email) TO LabAnalyst;
GRANT EXECUTE ON SCHEMA::sales TO LabSalesApp;
DENY SELECT ON OBJECT::sales.[Order] TO LabSalesApp;
GO
CREATE OR ALTER PROCEDURE sales.usp_ReadTenantOrders AS
BEGIN
    SET NOCOUNT ON;
    SELECT OrderId, TenantId FROM sales.[Order] ORDER BY OrderId;
END;
GO

-- Task 4 - Verify tenant access and ownership chaining
-- The chosen tenant here is a test fixture. For a trusted application, set it from
-- the validated caller identity on each newly checked-out connection. End users
-- must not be able to send arbitrary SQL or choose their own session context.
EXEC sys.sp_set_session_context @key = N'TenantId', @value = 1;
EXECUTE AS USER = 'LabTenantA';
SELECT OrderId, TenantId FROM sales.[Order]; -- Only tenant 1.
BEGIN TRANSACTION;
INSERT sales.[Order] (CustomerId, TenantId) VALUES (1, 1);
ROLLBACK TRANSACTION; -- The permitted insert succeeds without changing the fixture.
BEGIN TRY
    INSERT sales.[Order] (CustomerId, TenantId) VALUES (1, 2);
    THROW 50010, 'RLS should have rejected this insert.', 1;
END TRY
BEGIN CATCH
    SELECT ERROR_NUMBER() AS ErrorNumber, ERROR_MESSAGE() AS RlsMessage; -- Expected error 33504.
END CATCH;
REVERT;

EXEC sys.sp_set_session_context @key = N'TenantId', @value = 2;
EXECUTE AS USER = 'LabTenantB';
EXEC sales.usp_ReadTenantOrders; -- Only tenant 2. Shared dbo ownership chains through the procedure.
BEGIN TRY
    EXEC(N'SELECT OrderId FROM sales.[Order];');
END TRY
BEGIN CATCH
    SELECT ERROR_NUMBER() AS ErrorNumber, ERROR_MESSAGE() AS PermissionMessage; -- Expected error 229.
END CATCH;
REVERT;


-- Task 5 - Verify analyst masking
EXEC sys.sp_set_session_context @key = N'TenantId', @value = NULL;
EXECUTE AS USER = 'LabTenantA';
SELECT OrderId, TenantId FROM sales.[Order]; -- No rows without tenant context.
REVERT;
EXECUTE AS USER = 'LabAnalyst';
SELECT CustomerId, Email, Phone, CreditLimit FROM sales.Customer; -- Real Email, masked Phone and CreditLimit.
REVERT;

-- Dynamic data masking changes displayed values for callers without UNMASK.
-- Grant underlying SELECT narrowly. DDM does not encrypt data.
