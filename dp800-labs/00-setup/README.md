# Setup and baseline

## Table of contents

- [Initial Setup](#initial-setup)
- [Task 1 - Initialize local databases](#task-1---initialize-local-databases)
- [Task 2 - Verify engine and compatibility](#task-2---verify-engine-and-compatibility)
- [Task 3 - Capture baseline assessment](#task-3---capture-baseline-assessment)
- [Task 4 - Record source control status](#task-4---record-source-control-status)

## Initial Setup

SQL Server 2025 Developer in Docker or an installed SQL Server 2025 instance, VS Code or SSMS.

Complete the tasks in order and record actual results under each task.

## Task 1 - Initialize local databases

Choose Docker or the installed Windows SQL Server instance. For Docker, run the platform setup script with a strong local SA password and connect to localhost,1433 after the container is healthy. For an installed instance, run `./scripts/setup.ps1 -ServerInstance 'localhost\MSSQLSERVER2025'` (replace the instance name as appropriate) and connect using Windows authentication. Verify both databases exist and compatibility level is 170.

**Verification results**

- [ ] Completed and evidence recorded.

## Task 2 - Verify engine and compatibility

Return @@VERSION and compatibility levels for AdventureWorks2022 and Dp800Lab; record the actual version and verify both are 170.

**Verification results**

- [ ] Completed and evidence recorded.

## Task 3 - Capture baseline assessment

Read the DP-800 outline and take the practice assessment before studying. Record date, score and three weakest skills in root README.

**Verification results**

- [ ] Completed and evidence recorded.

## Task 4 - Record source control status

Check remote and status, confirm .env is ignored and push baseline notes to the existing authorized private remote when doing the lab.

**Verification results**

- [ ] Completed and evidence recorded.
