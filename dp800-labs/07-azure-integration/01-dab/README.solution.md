# M7-01 solution · Data API builder

## Table of contents

- [Initial Setup](#initial-setup)
- [Task 1 - Prepare API database fixture](#task-1---prepare-api-database-fixture)
- [Task 2 - Configure API entities and policies](#task-2---configure-api-entities-and-policies)
- [Task 3 - Exercise REST and GraphQL](#task-3---exercise-rest-and-graphql)

## Initial Setup

Local Dp800Lab; DAB CLI, Entra directory and API token for single-tenant fixture.

The local API uses a dedicated `api` schema in Dp800Lab so the UUID tenant claim does not conflict with the integer tenants in M4-02. It is a single-Entra-tenant lab. Substitute your Entra directory ID in the table definition and configure DAB to validate tokens issued by the same tenant.

## Task 1 - Prepare API database fixture

~~~sql
USE Dp800Lab;
GO
SET ANSI_NULLS, ANSI_PADDING, ANSI_WARNINGS, ARITHABORT, CONCAT_NULL_YIELDS_NULL, QUOTED_IDENTIFIER ON;
SET NUMERIC_ROUNDABORT OFF;
GO
CREATE SCHEMA api AUTHORIZATION dbo;
GO
CREATE TABLE api.Customer (CustomerId int PRIMARY KEY, DisplayName nvarchar(100) NOT NULL);
CREATE TABLE api.Product (ProductId int PRIMARY KEY, Name nvarchar(100) NOT NULL, ListPrice decimal(10,2) NOT NULL);
CREATE TABLE api.[Order]
(
    OrderId int IDENTITY PRIMARY KEY,
    CustomerId int NOT NULL REFERENCES api.Customer(CustomerId),
    ProductId int NOT NULL REFERENCES api.Product(ProductId),
    Quantity int NOT NULL CHECK (Quantity > 0),
    TenantId AS CONVERT(varchar(36), '00000000-0000-0000-0000-000000000000') PERSISTED
);
INSERT api.Customer VALUES (1,N'Synthetic cyclist'), (2,N'Test customer');
INSERT api.Product VALUES (1,N'Bell',12.50),(2,N'Saddle bag',24.95),(3,N'Floor pump',32.00);
INSERT api.[Order] (CustomerId, ProductId, Quantity) VALUES (1,1,2),(1,2,1);
GO
CREATE VIEW api.vProductSummary AS
SELECT ProductId, Name, ListPrice FROM api.Product WHERE ListPrice < 30;
GO
CREATE PROCEDURE api.usp_PlaceOrder @CustomerId int, @ProductId int, @Quantity int AS
BEGIN
    SET NOCOUNT ON;
    INSERT api.[Order] (CustomerId, ProductId, Quantity)
    OUTPUT inserted.OrderId, inserted.CustomerId, inserted.ProductId, inserted.Quantity
    VALUES (@CustomerId, @ProductId, @Quantity);
END;
GO
~~~

Create a dedicated SQL login in master and a mapped database user in Dp800Lab. Substitute a strong local password without committing it.

~~~sql
USE master;
CREATE LOGIN dp800_dab WITH PASSWORD = '<strong local password>';
GO
USE Dp800Lab;
CREATE USER dp800_dab FOR LOGIN dp800_dab;
GRANT SELECT ON OBJECT::api.Customer TO dp800_dab;
GRANT SELECT ON OBJECT::api.Product TO dp800_dab;
GRANT SELECT ON OBJECT::api.vProductSummary TO dp800_dab;
GRANT SELECT, INSERT, UPDATE, DELETE ON OBJECT::api.[Order] TO dp800_dab;
GRANT EXECUTE ON OBJECT::api.usp_PlaceOrder TO dp800_dab;
~~~

Configure its encrypted connection string as `DAB_CONNSTRING` in the local environment. The procedure returns one result set to the API. The generated tenant column cannot be assigned or changed by a request.

## Task 2 - Configure API entities and policies

~~~bash
dotnet tool install --global Microsoft.DataApiBuilder
dab init --database-type mssql --connection-string "@env('DAB_CONNSTRING')" --host-mode Development
dab add Product --source api.Product --permissions 'anonymous:read' \
  --cache.enabled true --cache.ttl-seconds 60
dab add Customer --source api.Customer --permissions 'authenticated:read' --graphql customer:customers
dab add Order --source 'api.[Order]' --permissions 'authenticated:*'
dab add ProductSummary --source api.vProductSummary --source.type view \
  --source.key-fields ProductId --permissions 'authenticated:read'
dab add PlaceOrder --source api.usp_PlaceOrder --source.type stored-procedure \
  --permissions 'authenticated:execute' --rest.methods post --graphql false
dab update Customer --relationship orders --cardinality many \
  --target.entity Order --relationship.fields CustomerId:CustomerId
dab configure --runtime.cache.enabled true --runtime.cache.ttl-seconds 30 \
  --runtime.host.authentication.provider EntraID \
  --runtime.host.authentication.jwt.issuer "https://login.microsoftonline.com/$DAB_TENANT_ID/v2.0" \
  --runtime.host.authentication.jwt.audience "$DAB_JWT_AUDIENCE"
~~~

In `dab-config.json`, replace the generated `Order.permissions` with the following. Keep Product's cache enabled at 60 seconds, with Order caching disabled.

~~~json
[
  {
    "role": "authenticated",
    "actions": [
      { "action": "read", "policy": { "database": "@item.TenantId eq @claims.tid" } },
      { "action": "create" },
      { "action": "update", "policy": { "database": "@item.TenantId eq @claims.tid" } },
      { "action": "delete", "policy": { "database": "@item.TenantId eq @claims.tid" } }
    ]
  }
]
~~~

DAB database policies do not apply to create. This fixture uses single-tenant issuer validation and a database-generated tenant ID to keep creation scoped. For a multi-tenant application, establish the tenant from trusted request identity and enforce it on writes in the database or application. Review DAB's feature support before exposing policy-bound orders over additional channels. Validate the config with `dab validate` and start it with `dab start`. [DAB policies](https://learn.microsoft.com/azure/data-api-builder/concept/security/database-policies) · [DAB CLI](https://learn.microsoft.com/azure/data-api-builder/command-line)

## Task 3 - Exercise REST and GraphQL

Use the loopback URL printed by DAB and a valid API access token from the configured tenant. Keep the token in a private environment variable for the REST client.

~~~http
@base = http://localhost:5000
@token = {{$processEnv DAB_ACCESS_TOKEN}}

### Anonymous, cached catalog with projection, filter and deterministic order
GET {{base}}/api/Product?$first=1&$filter=ListPrice%20gt%2010&$orderby=ProductId%20asc&$select=ProductId,Name

### Repeat the catalog GET within 60 seconds to check DAB cache telemetry
GET {{base}}/api/Product?$first=1&$filter=ListPrice%20gt%2010&$orderby=ProductId%20asc&$select=ProductId,Name

### Paste the exact nextLink from the first response into the environment and replay it
GET {{$processEnv DAB_CATALOG_NEXT_LINK}}

### Denied without a token
GET {{base}}/api/Order

### Authenticated view
GET {{base}}/api/ProductSummary
Authorization: Bearer {{token}}

### Authenticated order create (TenantId is generated by SQL)
POST {{base}}/api/Order
Authorization: Bearer {{token}}
Content-Type: application/json

{"CustomerId":1,"ProductId":2,"Quantity":3}

### Tenant-scoped order list
GET {{base}}/api/Order?$first=2&$orderby=OrderId%20asc
Authorization: Bearer {{token}}

### Stored procedure endpoint
POST {{base}}/api/PlaceOrder
Authorization: Bearer {{token}}
Content-Type: application/json

{"CustomerId":1,"ProductId":1,"Quantity":1}

### GET must be rejected for the POST-only procedure
GET {{base}}/api/PlaceOrder
Authorization: Bearer {{token}}

### Replace 3 with the ID returned by POST /api/Order
PATCH {{base}}/api/Order/OrderId/3
Authorization: Bearer {{token}}
Content-Type: application/json

{"Quantity":4}

### Nested relationship and child pagination
POST {{base}}/graphql
Authorization: Bearer {{token}}
Content-Type: application/json

{"query":"{ customers(first: 2) { items { CustomerId DisplayName orders(first: 1) { items { OrderId Quantity } endCursor hasNextPage } } } }"}

### Replace 3 with the ID returned by POST /api/Order
DELETE {{base}}/api/Order/OrderId/3
Authorization: Bearer {{token}}
~~~

For a second GraphQL child page, send the first child's `endCursor` as the `after` argument to `orders`, querying that customer only. If the generated names differ in your installation, inspect the development GraphQL schema. Verify anonymous Order access fails, the view is protected, the two writes get distinct IDs, and the relationship returns only each customer's orders. A GET against PlaceOrder should be rejected because it is POST-only.
