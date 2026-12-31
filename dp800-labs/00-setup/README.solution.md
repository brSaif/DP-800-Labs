# M0 solution · Setup and baseline

## Table of contents

- [Initial Setup](#initial-setup)
- [Task 1 - Initialize local databases](#task-1---initialize-local-databases)
- [Task 2 - Verify engine and compatibility](#task-2---verify-engine-and-compatibility)
- [Task 3 - Capture baseline assessment](#task-3---capture-baseline-assessment)
- [Task 4 - Record source control status](#task-4---record-source-control-status)

## Initial Setup

SQL Server 2025 Developer in Docker or installed locally on Windows; VS Code or SSMS.

## Task 1 - Initialize local databases

### Option 1 — Docker

From the lab folder, initialize the Docker environment:

~~~bash
cp -n .env.example .env
# Edit .env to provide a strong MSSQL_SA_PASSWORD.
bash ./scripts/setup.sh
docker compose ps
~~~

On Windows, use `./scripts/setup.ps1` in PowerShell. Connect with the VS Code MSSQL extension or SSMS to `localhost,1433` as `sa`, using the password in `.env`. The container's self-signed TLS certificate can be trusted for this local connection.

### Option 2 — Installed SQL Server on Windows

~~~powershell
./scripts/setup.ps1 -ServerInstance 'localhost\MSSQLSERVER2025'
~~~

Connect to the named instance with Windows authentication. The script checks that the engine is SQL Server 2025, uses its configured data and log directories when restoring a missing AdventureWorks2022 database, creates Dp800Lab if absent and sets compatibility level 170. The service account must be able to read the backup. Existing databases and their data are preserved.

## Task 2 - Verify engine and compatibility

~~~sql
SELECT @@VERSION AS ServerVersion;
SELECT name, compatibility_level
FROM sys.databases
WHERE name IN (N'AdventureWorks2022', N'Dp800Lab')
ORDER BY name;
~~~

The expected engine is SQL Server 2025 Developer Edition (17.x). Both database rows should show compatibility level 170. Save the actual version string from your instance in the setup checklist.

For SQL Server 2025 RTM, inspect `sys.database_scoped_configurations` in Dp800Lab and enable `PREVIEW_FEATURES` if required for the preview-specific lab functions. Use the current cumulative update when feasible. [Preview feature status](https://learn.microsoft.com/sql/sql-server/preview-features-faq)

## Task 3 - Capture baseline assessment

Read the exam outline, take the practice assessment before studying, and sort the skills with missed questions by frequency. Record your actual score, attempt date, and three weakest skills in the study log. [DP-800 study guide](https://learn.microsoft.com/credentials/certifications/resources/study-guides/dp-800) · [Practice assessment](https://aka.ms/DP800-PA)

## Task 4 - Record source control status

Check `git remote -v` and `git status --short` before pushing any baseline notes. Confirm that `.env` is ignored with `git check-ignore .env`. Use the authorized existing remote and current branch for any push. If no remote is configured, record that condition and choose an authorized repository before publishing.
