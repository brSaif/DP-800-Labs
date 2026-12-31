# Tests and GitHub Actions pipeline

## Table of contents

- [Initial Setup](#initial-setup)
- [Task 1 - Write and run procedure unit tests](#task-1---write-and-run-procedure-unit-tests)
- [Task 2 - Create CI and deployment workflow](#task-2---create-ci-and-deployment-workflow)
- [Task 3 - Configure approvals and resolve a conflict](#task-3---configure-approvals-and-resolve-a-conflict)

## Initial Setup

Complete M6-01; use exercise branch, local SQL Server and GitHub repository settings.

Complete the tasks in order and record actual results under each task.

## Task 1 - Write and run procedure unit tests

Install pinned tSQLt in disposable Dp800Test, create tests/PlaceOrderTests.sql covering successful order/line, invalid quantity business error 50001, and unknown product rollback including audit/header counts. Run and record results.

**Verification results**

- [ ] Completed and evidence recorded.

## Task 2 - Create CI and deployment workflow

Create .github/workflows/sqlproj-ci.yml. On PR and default-branch push build local DACPAC, publish to temporary SQL Server 2025 service, install pinned tSQLt and run tests; build and upload Azure-compatible DACPAC. On default-branch push deploy only after checks and prod approval, authenticating via Azure OIDC and SQL access token. Use environment/repository variables and no real credentials in YAML. Describe unit versus integration tests and PR versus release checks.

**Verification results**

- [ ] Completed and evidence recorded.

## Task 3 - Configure approvals and resolve a conflict

Configure prod environment required reviewer and default-branch restriction, federated credential, SQL deployment user and network access. Add CODEOWNERS for /06-cicd-sqlproj/ using your GitHub username and ruleset requiring PR and build-test. Create two branches modifying same SQL line, resolve conflict, rebuild and open PR. Record green checks and production deployment waiting for review.

**Verification results**

- [ ] Completed and evidence recorded.
