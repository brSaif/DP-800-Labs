# Deploy DAB, monitor requests and handle changes

## Table of contents

- [Initial Setup](#initial-setup)
- [Task 1 - Deploy DAB to Azure Container Apps](#task-1---deploy-dab-to-azure-container-apps)
- [Task 2 - Monitor application requests](#task-2---monitor-application-requests)
- [Task 3 - Compare change mechanisms](#task-3---compare-change-mechanisms)
- [Task 4 - Implement SQL-triggered Function](#task-4---implement-sql-triggered-function)

## Initial Setup

Azure SQL dp800-ai, M7-01 configuration, Azure Container Apps, ACR, Application Insights and Functions.

Complete the tasks in order and record actual results under each task.

## Task 1 - Deploy DAB to Azure Container Apps

Deploy M7-01 api schema to Azure SQL, production JWT config, pinned image and HTTPS ingress. Enable App managed identity, grant exact SQL object permissions, configure registry pull and network connectivity, set environment connection string to managed identity. Verify public Product and authenticated Order requests.

**Verification results**

- [ ] Completed and evidence recorded.

## Task 2 - Monitor application requests

Wire Application Insights connection string via environment, redeploy and call Product endpoint. In Log Analytics return recent requests with time, name, result code, duration, operation ID and success; record trace ID.

**Verification results**

- [ ] Completed and evidence recorded.

## Task 3 - Compare change mechanisms

Create table comparing CES, CDC, Change Tracking, Functions SQL trigger and Logic Apps by captured data, typical delay, prerequisites and best use.

**Verification results**

- [ ] Completed and evidence recorded.

## Task 4 - Implement SQL-triggered Function

Enable database and sales.Order Change Tracking with two-day retention. If missing, create Order with generated OrderId and required CustomerId. Configure managed identity with SELECT/VIEW CHANGE TRACKING and extension lease permissions. Create isolated C# function in functions/ logging OrderId and operation for each received change. Deploy, insert customer 9001 order in fixture, capture inserted ID and matching Insert log.

**Verification results**

- [ ] Completed and evidence recorded.
