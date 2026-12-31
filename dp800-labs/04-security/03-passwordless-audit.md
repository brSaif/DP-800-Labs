# Passwordless access, auditing and endpoint security

## Table of contents

- [Initial Setup](#initial-setup)
- [Task 1 - Configure passwordless SQL access](#task-1---configure-passwordless-sql-access)
- [Task 2 - Enable and query audit events](#task-2---enable-and-query-audit-events)
- [Task 3 - Configure model credentials](#task-3---configure-model-credentials)
- [Task 4 - Configure DAB authorization](#task-4---configure-dab-authorization)

## Initial Setup

Azure SQL dp800-ai; Entra administrator, app identity, Log Analytics workspace and Azure OpenAI resource.

Complete the tasks in order and record actual results under each task.

## Task 1 - Configure passwordless SQL access

Set Entra administrator and Entra-only authentication. In schema `securitydemo`, create Customer (CustomerId key, Email required) and Order (OrderId key, CustomerId foreign key). Seed customer 1 with `audit@example.test` and order 1 for that customer. Create `securitydemo.usp_ReadOrders` returning OrderId and CustomerId. Create database user app-identity for the actual Entra principal used by the app and role AppOrderReader with EXECUTE only on this procedure. Test a passwordless encrypted .NET SqlClient connection, successful procedure execution and denied direct Customer SELECT. Document developer and managed identity authentication modes.

**Verification results**

- [ ] Completed and evidence recorded.

## Task 2 - Enable and query audit events

Send auditing events to Log Analytics. Attempt to connect as an Entra identity without database access and run a SELECT on securitydemo.Customer as the administrator. Write KQL returning timestamp, database, principal, action, success, IP and statement over the last 24 hours. Explain object-level auditing for authoritative records.

**Verification results**

- [ ] Completed and evidence recorded.

## Task 3 - Configure model credentials

Enable SQL server managed identity, grant access to the Azure OpenAI account, and create database-scoped credential for the exact endpoint origin with Managed Identity and Cognitive Services resource audience.

**Verification results**

- [ ] Completed and evidence recorded.

## Task 4 - Configure DAB authorization

Document Entra JWT issuer/audience, authenticated roles and entity actions across REST, GraphQL and MCP. Specify public Product read and tenant-scoped Order access. In M7-01 verify a valid token, an unauthenticated request and a token from an untrusted tenant (if available); describe how missing claims and write-side enforcement are handled.

**Verification results**

- [ ] Completed and evidence recorded.
