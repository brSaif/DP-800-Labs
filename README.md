# DP-800 Lab Repository

Hands-on preparation for the Microsoft Certified SQL AI Developer Associate exam (DP-800). The repository combines guided Microsoft Learn exercises, independent requirements and reference solutions, and personal study materials.

## Table of contents

- [Repository layout](#repository-layout)
- [Getting started](#getting-started)
- [AI lab paths](#ai-lab-paths)
- [Lab modules](#lab-modules)
- [Study notes and resources](#study-notes-and-resources)

## Repository layout

| Directory | Purpose |
| --- | --- |
| [dp800-labs](dp800-labs/README.md) | Independent labs, requirements, solutions, cheat sheets and flashcards |
| [mslearn-sql-developer](mslearn-sql-developer/readme.md) | Microsoft Learn lab material and follow-along practice |
| [T-SQL practice](mslearn-sql-developer/TSQL.PRACTICE/) | Additional SQL exercises, including Gemini integration |

## Getting started

### Option 1 — SQL Server 2025 in Docker

From the repository root:

```bash
cd dp800-labs
./scripts/setup.sh
```

On Windows, run `./dp800-labs/scripts/setup.ps1` from the repository root instead. The scripts restore AdventureWorks2022 and create Dp800Lab if needed. Configure the local SQL password in `.env`.

### Option 2 — Installed SQL Server 2025 on Windows

```powershell
./dp800-labs/scripts/setup.ps1 -ServerInstance 'localhost\MSSQLSERVER2025'
```

Use Windows authentication and the name of your installed instance. Existing databases are preserved. See [setup requirements](dp800-labs/00-setup/README.md) and [setup solution](dp800-labs/00-setup/README.solution.md) for full instructions.

## AI lab paths

Modules M8–M10 support two paths. Both use the same product catalog, task requirements and 1,536-dimensional vectors.

| Feature | Azure path | Local Gemini path |
| --- | --- | --- |
| Database | Azure SQL `dp800-ai` | SQL Server 2025 `Dp800AiLocal` |
| Embedding model | Azure OpenAI `text-embedding-3-small` | Gemini `gemini-embedding-001` |
| Chat | Azure OpenAI | Gemini OpenAI-compatible chat API |
| Model access | Managed identity | Database-scoped API-key credential |
| Scheduled maintenance | Azure Elastic Jobs | SQL Server Agent |
| Retrieval | Full-text, exact vector, ANN and RRF | Full-text, exact vector, preview DiskANN and RRF |

Follow the [Azure path](dp800-labs/08-models-embeddings/README.md#azure-sql-and-azure-openai) to practice Azure-specific administration. For the [SQL Server + Gemini path](dp800-labs/08-models-embeddings/README.md#local-sql-server-and-gemini), use an installed SQL Server or a suitably configured Docker instance and an authorized Gemini API key. Model requests still go to the Gemini API, and SQL Server 2025 preview vector indexes have additional limitations compared with Azure SQL.

For Azure identity, auditing and deployment skills in M4 and M7, retain the corresponding Azure exercises.

## Lab modules

Each independent lab provides a numbered requirement file and corresponding solution. Complete the tasks in order and record the verification results.

| Module | Theme |
| --- | --- |
| M0 | [Setup and baseline](dp800-labs/00-setup/) |
| M1 | [Database objects](dp800-labs/01-database-objects/) |
| M2 | [Advanced T-SQL and programmability](dp800-labs/02-advanced-tsql/) |
| M3 | [AI-assisted tools and MCP](dp800-labs/03-ai-assisted-tools/) |
| M4 | [Security and compliance](dp800-labs/04-security/) |
| M5 | [Performance and concurrency](dp800-labs/05-performance/) |
| M6 | [CI/CD with SQL Database Projects](dp800-labs/06-cicd-sqlproj/) |
| M7 | [Azure integration](dp800-labs/07-azure-integration/) |
| M8 | [Models and embeddings](dp800-labs/08-models-embeddings/) |
| M9 | [Intelligent search](dp800-labs/09-intelligent-search/) |
| M10 | [Retrieval-augmented generation](dp800-labs/10-rag/) |

## Study notes and resources

- [DP-800 certification — Notion study page](https://app.notion.com/p/43150916cf898115bfa1d4d4721134a0?pvs=204)
- [DP-800 Review Cheat Sheets — Notion](https://app.notion.com/p/43650916cf8981fe9d9ce88adf1e27c5?pvs=204)
- [Repository cheat sheets](dp800-labs/cheatsheets/README.md)
- [Repository flashcards](dp800-labs/flashcards/README.md)
- [Microsoft DP-800 study guide](https://learn.microsoft.com/credentials/certifications/resources/study-guides/dp-800)
- [Microsoft practice assessment](https://aka.ms/DP800-PA)
