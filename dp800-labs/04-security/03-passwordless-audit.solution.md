# M4-03 solution · Passwordless access, auditing and endpoints

## Table of contents

- [Initial Setup](#initial-setup)
- [Task 1 - Configure passwordless SQL access](#task-1---configure-passwordless-sql-access)
- [Task 2 - Enable and query audit events](#task-2---enable-and-query-audit-events)
- [Task 3 - Configure model credentials](#task-3---configure-model-credentials)
- [Task 4 - Configure DAB authorization](#task-4---configure-dab-authorization)

## Initial Setup

Azure SQL dp800-ai; Entra administrator, app identity, Log Analytics workspace and Azure OpenAI resource.

## Task 1 - Configure passwordless SQL access

Set an Entra administrator on the logical server, enable Microsoft Entra-only authentication, and connect as that admin directly to `dp800-ai`. Create a dedicated fixture so the later AI catalog can own the `sales.Product` schema independently. Replace `app-identity` with the actual Entra principal used by the app.

~~~sql
CREATE SCHEMA securitydemo AUTHORIZATION dbo;
GO
CREATE TABLE securitydemo.Customer (CustomerId int PRIMARY KEY, Email nvarchar(254) NOT NULL);
CREATE TABLE securitydemo.[Order] (OrderId int PRIMARY KEY, CustomerId int NOT NULL
    REFERENCES securitydemo.Customer(CustomerId));
INSERT securitydemo.Customer VALUES (1, N'audit@example.test');
INSERT securitydemo.[Order] VALUES (1, 1);
GO
CREATE PROCEDURE securitydemo.usp_ReadOrders AS
    SELECT OrderId, CustomerId FROM securitydemo.[Order] ORDER BY OrderId;
GO
CREATE USER [app-identity] FROM EXTERNAL PROVIDER;
CREATE ROLE AppOrderReader;
GRANT EXECUTE ON OBJECT::securitydemo.usp_ReadOrders TO AppOrderReader;
ALTER ROLE AppOrderReader ADD MEMBER [app-identity];
~~~

Microsoft.Data.SqlClient supports this connection pattern. On Microsoft.Data.SqlClient 7+, also install `Microsoft.Data.SqlClient.Extensions.Azure` for the Entra authentication modes. Locally the default chain can pick up a signed-in developer credential; create the database user for that developer if running locally. In Azure, use `Active Directory Managed Identity` to select the managed identity explicitly. A user-assigned managed identity uses its client ID as User ID. The executing principal should have only the role granted above.

~~~csharp
using Microsoft.Data.SqlClient;

var server = Environment.GetEnvironmentVariable("DP800_SQL_SERVER")
    ?? throw new InvalidOperationException("Set DP800_SQL_SERVER.");
await using var connection = new SqlConnection(
    $"Server=tcp:{server},1433;Database=dp800-ai;Encrypt=True;" +
    "TrustServerCertificate=False;Authentication=Active Directory Default;");
await connection.OpenAsync();
await using var command = new SqlCommand("EXEC securitydemo.usp_ReadOrders", connection);
await using (var rows = await command.ExecuteReaderAsync())
{
    while (await rows.ReadAsync())
        Console.WriteLine($"Order {rows.GetInt32(0)}, customer {rows.GetInt32(1)}");
}
command.CommandText = "SELECT Email FROM securitydemo.Customer";
try
{
    await command.ExecuteScalarAsync();
    throw new InvalidOperationException("Unexpected direct table access.");
}
catch (SqlException ex) when (ex.Number == 229)
{
    Console.WriteLine("Direct table access denied as expected.");
}
~~~

[Entra authentication with Microsoft.Data.SqlClient](https://learn.microsoft.com/sql/connect/ado-net/sql/azure-active-directory-authentication)

## Task 2 - Enable and query audit events

On the Azure SQL logical server under Auditing, enable auditing and select a Log Analytics workspace. Include failed database authentication and batch completion events. Try connecting with an Entra principal that has no access to `dp800-ai`; as an administrator run `SELECT CustomerId, Email FROM securitydemo.Customer;`. Use this query for diagnostic settings that route SQLSecurityAuditEvents to `AzureDiagnostics`. Check the destination's table and schema if using resource-specific storage.

~~~kusto
AzureDiagnostics
| where TimeGenerated > ago(24h)
| where Category == "SQLSecurityAuditEvents"
| where (action_id_s == "LGIF")
    or (statement_s has "SELECT" and statement_s contains "Customer")
| project TimeGenerated, database_name_s, server_principal_name_s,
          action_id_s, succeeded_s, client_ip_s, statement_s
| order by TimeGenerated desc
~~~

The SELECT filter is a statement-text triage query. For authoritative access records on one sensitive object, configure an object-level SELECT audit action and use its object fields. Audit destinations can include statement text and need controlled access. [Azure SQL auditing](https://learn.microsoft.com/azure/azure-sql/database/auditing-overview)

## Task 3 - Configure model credentials

Enable the SQL logical server's managed identity and grant it Cognitive Services OpenAI User at the target Azure OpenAI account. Use the exact endpoint origin as the credential name for the REST call.

~~~sql
IF NOT EXISTS (SELECT 1 FROM sys.database_scoped_credentials
               WHERE name = N'https://YOUR-RESOURCE.openai.azure.com')
    CREATE DATABASE SCOPED CREDENTIAL [https://YOUR-RESOURCE.openai.azure.com]
    WITH IDENTITY = 'Managed Identity',
         SECRET = '{"resourceid":"https://cognitiveservices.azure.com"}';
~~~

## Task 4 - Configure DAB authorization

Configure DAB's `runtime.host.authentication` provider and JWT fields. Apply authorization to entities and actions used over REST, GraphQL and the enabled MCP surface. The application's JWT audience is the DAB API audience. The DAB host identity authenticating to SQL is separate.

~~~json
{
  "host": {
    "mode": "production",
    "authentication": {
      "provider": "EntraID",
      "jwt": {
        "issuer": "https://login.microsoftonline.com/<tenant-id>/v2.0",
        "audience": "<DAB application token audience>"
      }
    }
  }
}
~~~

Use `anonymous:read` only for the public Product entity. For an authenticated Order action, use a scoped database policy such as `@item.TenantId eq @claims.tid` on the supported read, update and delete actions. For the single-tenant fixture in M7-01, a valid token from the configured issuer succeeds and an unauthenticated request or token with an untrusted issuer fails. A database policy referring to a missing claim denies the operation. Establish the tenant from trusted identity on writes because database policies do not apply to create. Complete the live tests in M7-01. [DAB authentication](https://learn.microsoft.com/azure/data-api-builder/concept/security/authentication) · [DAB database policies](https://learn.microsoft.com/azure/data-api-builder/concept/security/database-policies)
