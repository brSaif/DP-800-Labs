# M7-02 solution · Deploy DAB, monitor requests and handle changes

## Table of contents

- [Initial Setup](#initial-setup)
- [Task 1 - Deploy DAB to Azure Container Apps](#task-1---deploy-dab-to-azure-container-apps)
- [Task 2 - Monitor application requests](#task-2---monitor-application-requests)
- [Task 3 - Compare change mechanisms](#task-3---compare-change-mechanisms)
- [Task 4 - Implement SQL-triggered Function](#task-4---implement-sql-triggered-function)

## Initial Setup

Azure SQL dp800-ai, M7-01 configuration, Azure Container Apps, ACR, Application Insights and Functions.

## Task 1 - Deploy DAB to Azure Container Apps

Use the M7-01 configuration and install its `api` schema in `dp800-ai`, omitting `USE Dp800Lab`. Configure production mode and the Entra JWT issuer and audience for your deployment. Leave the connection string as `@env('DAB_CONNSTRING')`. Pin a tested DAB image tag.

~~~dockerfile
FROM mcr.microsoft.com/azure-databases/data-api-builder:<tested-tag>
COPY dab-config.json /App/dab-config.json
~~~

Build and push the image to Azure Container Registry. Create the Container App using that image, configure HTTPS ingress to port 5000, and enable a system-assigned identity. Give the registry pull identity `AcrPull` when using managed registry authentication. Configure network access from Container Apps to the Azure SQL server. In `dp800-ai`, as the Entra administrator:

~~~sql
CREATE USER [dp800-dab] FROM EXTERNAL PROVIDER;
GRANT SELECT ON OBJECT::api.Customer TO [dp800-dab];
GRANT SELECT ON OBJECT::api.Product TO [dp800-dab];
GRANT SELECT ON OBJECT::api.vProductSummary TO [dp800-dab];
GRANT SELECT, INSERT, UPDATE, DELETE ON OBJECT::api.[Order] TO [dp800-dab];
GRANT EXECUTE ON OBJECT::api.usp_PlaceOrder TO [dp800-dab];
~~~

Use the Container App's actual identity name in the SQL grants. Set the application environment variable:

~~~text
DAB_CONNSTRING=Server=tcp:<server>.database.windows.net,1433;Database=dp800-ai;Encrypt=True;TrustServerCertificate=False;Authentication=Active Directory Managed Identity;
~~~

After the revision is healthy, repeat the M7-01 public Product and authenticated Order requests using the HTTPS endpoint. [Managed identity quickstart](https://learn.microsoft.com/azure/data-api-builder/quickstart/authentication-managed-identity) · [Container Apps deployment](https://learn.microsoft.com/azure/data-api-builder/deployment/azure-container-apps)

## Task 2 - Monitor application requests

Create a workspace-based Application Insights resource. Set its connection string in the app environment. Before building the image, configure DAB to export its telemetry with the environment-backed string.

~~~bash
dab add-telemetry --app-insights-conn-string "@env('APPLICATIONINSIGHTS_CONNECTION_STRING')"
~~~

Configure `APPLICATIONINSIGHTS_CONNECTION_STRING` on the Container App, redeploy, and call `GET /api/Product`. In the linked Log Analytics workspace, find the request and record its operation ID and duration. The Application Insights resource-scoped query surface may expose `requests` with different column names. [DAB telemetry command](https://learn.microsoft.com/azure/data-api-builder/command-line/dab-add-telemetry)

~~~kusto
AppRequests
| where TimeGenerated > ago(30m)
| where Url contains "/api/Product"
| project TimeGenerated, Name, ResultCode, DurationMs, OperationId, Success
| order by TimeGenerated desc
~~~

## Task 3 - Compare change mechanisms

| Mechanism | Captures | Typical delay | Prerequisites and best fit |
| --- | --- | --- | --- |
| Change Event Streaming (CES) | Committed DML changes and configured old/new values as events | Near real time | Supported SQL engine and configured Event Hubs or Fabric Eventstream target. Use for event-driven consumers. |
| Change Data Capture (CDC) | Log-derived row values and operation metadata, including updates before/after | Asynchronous capture plus consumer polling | Enable database and table CDC. Use when downstream consumers need row history or replay within retention. |
| Change Tracking | Changed keys, latest operation and optional updated-column metadata | Consumer poll interval | Enable database and table CT, use primary keys and version checkpoints. Use for incremental state sync. |
| Functions SQL trigger | A batch of net row changes, with operation and item | Trigger poll interval and scheduling | CT, Functions SQL extension, and tracking/lease permissions. Use for application code reacting to changes. |
| Logic Apps | Changes exposed by the chosen SQL connector trigger | Connector polling cadence | Managed connection and trigger-specific table prerequisites. Use for low-code workflows and integrations. |

[Azure SQL change tracking](https://learn.microsoft.com/sql/relational-databases/track-changes/about-change-tracking-sql-server) · [Change Event Streaming](https://learn.microsoft.com/sql/relational-databases/track-changes/change-event-streaming/overview)

## Task 4 - Implement SQL-triggered Function

Use the existing Azure `sales.[Order]` if present. If this Azure database only has the DAB schema, initialize an independent fixture for the trigger.

~~~sql
IF SCHEMA_ID(N'sales') IS NULL EXEC(N'CREATE SCHEMA sales AUTHORIZATION dbo;');
IF OBJECT_ID(N'sales.[Order]', N'U') IS NULL
    CREATE TABLE sales.[Order] (OrderId int IDENTITY PRIMARY KEY, CustomerId int NOT NULL);
GO
ALTER DATABASE CURRENT SET CHANGE_TRACKING = ON
    (CHANGE_RETENTION = 2 DAYS, AUTO_CLEANUP = ON);
ALTER TABLE sales.[Order] ENABLE CHANGE_TRACKING;
GO
CREATE USER [dp800-function] FROM EXTERNAL PROVIDER;
GRANT SELECT, VIEW CHANGE TRACKING ON OBJECT::sales.[Order] TO [dp800-function];
IF SCHEMA_ID(N'az_func') IS NULL EXEC(N'CREATE SCHEMA az_func AUTHORIZATION dbo;');
GRANT CREATE TABLE TO [dp800-function];
GRANT ALTER, SELECT, INSERT, UPDATE, DELETE ON SCHEMA::az_func TO [dp800-function];
~~~

Scaffold an isolated C# Functions app in `functions/` with Azure Functions Core Tools and add `Microsoft.Azure.Functions.Worker.Extensions.Sql`. Use the project scaffold's worker startup and the following function class. Use a Function App identity named in the grants, and set `SqlConnectionString` using the same managed-identity connection pattern as DAB. Configure the Function App's storage and SQL networking.

~~~csharp
using System.Collections.Generic;
using Microsoft.Azure.Functions.Worker;
using Microsoft.Azure.Functions.Worker.Extensions.Sql;
using Microsoft.Extensions.Logging;

public sealed class OrderChanges(ILogger<OrderChanges> logger)
{
    [Function(nameof(OrderChanges))]
    public void Run(
        [SqlTrigger("[sales].[Order]", "SqlConnectionString")]
        IReadOnlyList<SqlChange<OrderRow>> changes)
    {
        foreach (var change in changes)
            logger.LogInformation("Order {OrderId}: {Operation}", change.Item.OrderId, change.Operation);
    }
}

public sealed class OrderRow
{
    public int OrderId { get; set; }
    public int CustomerId { get; set; }
}
~~~

After deployment, confirm the listener has initialized, execute `INSERT sales.[Order] (CustomerId) OUTPUT inserted.OrderId VALUES (9001);` in the fixture, and look for that ID and the Insert operation in Function logs. If using a different Order definition, provide its other required columns. CT can coalesce repeated updates. Use a replay-safe handler and monitor retries if you add side effects. [Azure Functions SQL trigger and permissions](https://learn.microsoft.com/azure/azure-functions/functions-bindings-azure-sql-trigger?pivots=programming-language-csharp&tabs=isolated-process)
