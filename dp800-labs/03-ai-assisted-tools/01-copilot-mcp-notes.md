# Copilot, instructions and MCP

## Table of contents

- [Initial Setup](#initial-setup)
- [Task 1 - Create repository instructions](#task-1---create-repository-instructions)
- [Task 2 - Create SQL-scoped instructions](#task-2---create-sql-scoped-instructions)
- [Task 3 - Configure read-only MCP](#task-3---configure-read-only-mcp)
- [Task 4 - Exercise Copilot tools](#task-4---exercise-copilot-tools)
- [Task 5 - Document Fabric setup](#task-5---document-fabric-setup)
- [Task 6 - Produce security checklist](#task-6---produce-security-checklist)

## Initial Setup

VS Code with Copilot and DAB; Dp800Lab after M1-01.

Complete the tasks in order and record actual results under each task.

## Task 1 - Create repository instructions

Create .github/copilot-instructions.md specifying T-SQL, schema qualification, explicit columns, transaction error handling, WHY comments and synthetic data.

**Verification results**

- [ ] Completed and evidence recorded.

## Task 2 - Create SQL-scoped instructions

Create .github/instructions/sql.instructions.md with applyTo '**/*.sql'; specify target engines, batch separators for modules, named constraints, deterministic ordering and prerequisites.

**Verification results**

- [ ] Completed and evidence recorded.

## Task 3 - Configure read-only MCP

Create dp800_mcp_reader with SELECT only on sales.vMcpCatalog exposing ProductId, Sku, Name and ListPrice. Configure a local SQL-backed MCP endpoint and .vscode/mcp.json; keep credentials in environment and prove the account cannot write or read customer/orders.

**Verification results**

- [ ] Completed and evidence recorded.

## Task 4 - Exercise Copilot tools

In agent mode ask for catalog SKUs and prices; record tool call and output. Disable the tool, repeat, switch model and compare available capabilities/results.

**Verification results**

- [ ] Completed and evidence recorded.

## Task 5 - Document Fabric setup

Describe required tenant and capacity settings and how to connect a lakehouse-backed MCP endpoint using Entra identity and approved tables.

**Verification results**

- [ ] Completed and evidence recorded.

## Task 6 - Produce security checklist

Document data leaving the machine, least privilege, prompt injection through results, tool review and credential storage.

**Verification results**

- [ ] Completed and evidence recorded.
