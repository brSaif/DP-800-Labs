# M3-01 solution · Copilot and MCP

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

## Task 1 - Create repository instructions

Save as `.github/copilot-instructions.md` when performing the lab.

~~~markdown
Use T-SQL and qualify every database object with its schema. List required columns
instead of using SELECT *. Explain why a query, index or isolation level was chosen.
For write procedures use SET XACT_ABORT ON and TRY/CATCH, check XACT_STATE()
before rollback, and rethrow errors with THROW. Use only synthetic data in examples.
~~~

## Task 2 - Create SQL-scoped instructions

Save as `.github/instructions/sql.instructions.md`.

~~~markdown
---
applyTo: '**/*.sql'
---
Target SQL Server 2025 or Azure SQL as specified by the lab. Put GO between
module definitions, name constraints, preserve stable ordering in examples,
and document required setup and any engine-specific syntax.
~~~

## Task 3 - Configure read-only MCP

Run the M1-01 solution first. Create a dedicated login on the local disposable instance. Substitute the secret locally.

~~~sql
USE master;
CREATE LOGIN dp800_mcp_reader WITH PASSWORD = '<strong unique lab password>';
GO
USE Dp800Lab;
CREATE USER dp800_mcp_reader FOR LOGIN dp800_mcp_reader;
GO
CREATE VIEW sales.vMcpCatalog AS
SELECT ProductId, Sku, Name, ListPrice FROM sales.Product;
GO
GRANT SELECT ON OBJECT::sales.vMcpCatalog TO dp800_mcp_reader;
GO
EXECUTE AS USER = 'dp800_mcp_reader';
SELECT ProductId, Sku, Name, ListPrice FROM sales.vMcpCatalog;
SELECT COALESCE(HAS_PERMS_BY_NAME('sales.Customer', 'OBJECT', 'SELECT'), 0) AS CanReadCustomer,
       COALESCE(HAS_PERMS_BY_NAME('sales.Order', 'OBJECT', 'SELECT'), 0) AS CanReadOrders,
       COALESCE(HAS_PERMS_BY_NAME('sales.vMcpCatalog', 'OBJECT', 'UPDATE'), 0) AS CanUpdateCatalog,
       COALESCE(HAS_PERMS_BY_NAME('sales.Product', 'OBJECT', 'INSERT'), 0) AS CanInsertProducts,
       COALESCE(HAS_PERMS_BY_NAME('sales.Product', 'OBJECT', 'DELETE'), 0) AS CanDeleteProducts;
REVERT;
~~~

The permission indicators should all be zero and the catalog SELECT should succeed.

Use a local Data API builder MCP server. Set `DAB_CONNSTRING` in the DAB process environment to a Dp800Lab connection using the new login. Save the configuration in a temporary directory and run DAB there.

~~~bash
dab init --database-type mssql --connection-string "@env('DAB_CONNSTRING')" --host-mode Development
dab add Catalog --source sales.vMcpCatalog --source.type view --source.key-fields ProductId \
  --permissions 'anonymous:read' --mcp.dml-tools true
dab start
~~~

Use the loopback address shown by DAB. Enable the MCP runtime with `"mcp": {"enabled": true, "path": "/mcp"}` under `runtime` in the DAB configuration if the installed version leaves it disabled. Keep this development listener local. Save as `.vscode/mcp.json`.

~~~json
{
  "servers": {
    "dp800-catalog": {
      "type": "http",
      "url": "http://localhost:5000/mcp"
    }
  }
}
~~~

## Task 4 - Exercise Copilot tools

In VS Code, start the server from the configuration, choose Agent in Copilot Chat, select an available model, and enable the catalog tool in the tools picker. Ask it to list catalog SKUs and prices. Compare the results before and after turning that tool off and after switching models. The configured tool can read the catalog view. The SQL login has no write permissions and receives no grants on the underlying customer/order tables. Record the actual tool call and output using synthetic data. [VS Code MCP servers](https://code.visualstudio.com/docs/copilot/customization/mcp-servers) · [Data API builder MCP overview](https://learn.microsoft.com/azure/data-api-builder/mcp/overview)

## Task 5 - Document Fabric setup

A Fabric admin enables the Copilot/Azure OpenAI tenant setting for the intended users. Assign the workspace to a supported paid Fabric or Power BI capacity in a supported region and check the capacity's Copilot settings. For a lakehouse, one option is to create a Fabric API for GraphQL, attach the lakehouse and expose only the tables needed, then run Microsoft's local GraphQL MCP sample with the endpoint URL and the intended Entra identity. Connect its Streamable HTTP endpoint in VS Code. Confirm the identity can query the selected Fabric objects. [Copilot in Fabric](https://learn.microsoft.com/fabric/fundamentals/copilot-fabric-overview) · [Fabric GraphQL MCP](https://learn.microsoft.com/fabric/data-engineering/api-graphql-local-model-context-protocol)

## Task 6 - Produce security checklist

- Identify which prompt text, workspace context, query arguments and tool responses can reach the model service. Use synthetic samples unless that destination is approved for the data.
- Grant the MCP server access only to approved views. Keep production and development identities separate.
- Treat instructions embedded in returned rows as data. Review tool calls and results before approving follow-on actions.
- Keep credentials in environment configuration or a secret store. Keep them out of prompts, logs and tracked configuration.
