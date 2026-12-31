# Data API builder configuration and entities

## Table of contents

- [Initial Setup](#initial-setup)
- [Task 1 - Prepare API database fixture](#task-1---prepare-api-database-fixture)
- [Task 2 - Configure API entities and policies](#task-2---configure-api-entities-and-policies)
- [Task 3 - Exercise REST and GraphQL](#task-3---exercise-rest-and-graphql)

## Initial Setup

Local Dp800Lab; DAB CLI, Entra directory and API token for single-tenant fixture.

Complete the tasks in order and record actual results under each task.

## Task 1 - Prepare API database fixture

Create api.Customer (CustomerId, DisplayName), api.Product (ProductId, Name, ListPrice), api.Order (OrderId generated, CustomerId/ProductId references, positive Quantity, generated TenantId from configured directory). Seed two customers, three products Bell 12.50, Saddle bag 24.95, Floor pump 32, two orders for customer 1. Create api.vProductSummary for prices below 30 and api.usp_PlaceOrder returning inserted OrderId, CustomerId, ProductId, Quantity. Grant DAB user only required object permissions.

**Verification results**

- [ ] Completed and evidence recorded.

## Task 2 - Configure API entities and policies

Install DAB and initialize environment-backed SQL connection. Expose Product anonymous read with 60s cache, Customer and ProductSummary authenticated read, Order authenticated CRUD with read/update/delete tenant policy against tid and database-generated tenant for creation, PlaceOrder authenticated execute POST only. Define Customer.orders one-to-many relationship. Enable 30s runtime cache, disable Order cache, configure Entra issuer and audience; validate and start.

**Verification results**

- [ ] Completed and evidence recorded.

## Task 3 - Exercise REST and GraphQL

Create requests.http: anonymous Product GET with first=1, ListPrice>10, ascending ID and projected ID/name; repeat for cache and follow nextLink. Verify unauthorized Order request denied. With valid token query view, create/list/update/delete Order, call PlaceOrder POST and verify GET rejected. Query nested customers/orders with child pagination; use returned cursor and verify parent scoping. Record actual response codes and IDs.

**Verification results**

- [ ] Completed and evidence recorded.
