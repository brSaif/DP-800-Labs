# dp800-labs

Hands-on labs, cheat sheets and flashcards from my prep for **Microsoft DP-800: Developing AI-Enabled Database Solutions** (SQL AI Developer Associate).
Local labs run on SQL Server 2025 Developer in Docker or an installed SQL Server 2025 instance, plus Azure SQL Database for the identity and AI modules.

## Start here (day 1)

From the lab folder containing `docker-compose.yml`, use the setup script below. Keep the existing Git repository and its configured remote. If starting from an archive, initialize a repository separately and confirm `.env` is ignored before committing.

**Option 1 — Docker**

```bash
./scripts/setup.sh          # Windows: ./scripts/setup.ps1
```

That starts SQL Server 2025, restores **AdventureWorks2022** and creates **Dp800Lab** (both at compat level 170).
Connect with VS Code (mssql extension) or SSMS 21: `localhost,1433`, user `sa`, password in `.env`.

**Option 2 — Installed SQL Server on Windows**

```powershell
./scripts/setup.ps1 -ServerInstance 'localhost\MSSQLSERVER2025'
```

This example connects to the installed SQL Server 2025 named instance using Windows authentication. It restores/creates missing lab databases and sets compatibility level 170. Existing databases are not restored over. Connect with SSMS or VS Code using the same instance name and Windows authentication. The SQL Server service account must be able to read the backup from the lab folder.

On SQL Server 2025 RTM, enable `PREVIEW_FEATURES` in `Dp800Lab` if required for the regex/fuzzy and JSON exercises. Newer cumulative updates make some of these features generally available. [Preview feature status](https://learn.microsoft.com/sql/sql-server/preview-features-faq)

Then open [`00-setup/README.md`](00-setup/README.md) and do the baseline. The [setup solution](00-setup/README.solution.md) follows the same tasks.

## How every day works

1. Open the requirement file linked in the module index. Review its table of contents and Initial Setup.
2. Read the relevant theory, then implement each numbered task in order using the stated requirements.
3. Record actual verification results under each task. Consult the linked solution, which uses the same task titles and order.
4. Commit: `git commit -am "M2-01: correlated + apply"` (one commit per lab).
5. Sundays: fill that week's cheat sheet + add 10-20 flashcards. That's it, no other decisions.

Conventions, so you never have to choose:
- Query labs use **AdventureWorks2022**; labs that build objects use **Dp800Lab** (each file says which).
- Commit straight to `main` until M6. From M6 on, every change goes through a PR (that's part of the lab).
- Modules M4-03 and M7-02 use Azure SQL services for the identity, audit and deployment exercises. For M8–M10 choose [Azure SQL with Azure OpenAI or local SQL Server with Gemini](08-models-embeddings/README.md). Both follow the same lab requirements. Azure SQL free-tier allowances are separate from model inference and other services. [Azure SQL Database free tier](https://learn.microsoft.com/azure/azure-sql/database/free-tier)

## Modules

| # | Module | Domain | Labs | Cheat sheet | Flashcards | Done |
|---|---|---|---|---|---|---|
| M0 | [Setup + baseline](00-setup/) | - | 1 | - | - | [ ] |
| M1 | [Database objects](01-database-objects/) | D1 Design & develop | 6 | [cheat sheet](cheatsheets/01-database-objects.md) | [cards](flashcards/01-database-objects.csv) | [ ] |
| M2 | [Advanced T-SQL & programmability](02-advanced-tsql/) | D1 Design & develop | 5 | [cheat sheet](cheatsheets/02-advanced-tsql.md) | [cards](flashcards/02-advanced-tsql.csv) | [ ] |
| M3 | [AI-assisted tools (Copilot + MCP)](03-ai-assisted-tools/) | D1 Design & develop | 1 | [cheat sheet](cheatsheets/03-ai-assisted-tools.md) | [cards](flashcards/03-ai-assisted-tools.csv) | [ ] |
| M4 | [Data security & compliance](04-security/) | D2 Secure, optimize, deploy | 3 | [cheat sheet](cheatsheets/04-security.md) | [cards](flashcards/04-security.csv) | [ ] |
| M5 | [Database performance](05-performance/) | D2 Secure, optimize, deploy | 2 | [cheat sheet](cheatsheets/05-performance.md) | [cards](flashcards/05-performance.csv) | [ ] |
| M6 | [CI/CD with SQL Database Projects](06-cicd-sqlproj/) | D2 Secure, optimize, deploy | 2 | [cheat sheet](cheatsheets/06-cicd-sqlproj.md) | [cards](flashcards/06-cicd-sqlproj.csv) | [ ] |
| M7 | [Integrate with Azure services](07-azure-integration/) | D2 Secure, optimize, deploy | 2 | [cheat sheet](cheatsheets/07-azure-integration.md) | [cards](flashcards/07-azure-integration.csv) | [ ] |
| M8 | [Models and embeddings](08-models-embeddings/) | D3 Implement AI | 3 | [cheat sheet](cheatsheets/08-models-embeddings.md) | [cards](flashcards/08-models-embeddings.csv) | [ ] |
| M9 | [Intelligent search](09-intelligent-search/) | D3 Implement AI | 4 | [cheat sheet](cheatsheets/09-intelligent-search.md) | [cards](flashcards/09-intelligent-search.csv) | [ ] |
| M10 | [Retrieval-augmented generation (RAG)](10-rag/) | D3 Implement AI | 1 | [cheat sheet](cheatsheets/10-rag.md) | [cards](flashcards/10-rag.csv) | [ ] |

Exam weights: D1 Design & develop 35-40% · D2 Secure, optimize, deploy 35-40% · D3 Implement AI 25-30%.

## Scores

| Date | Attempt | Score | Weakest areas |
|---|---|---|---|
| | Practice assessment (baseline) | | |
| | Practice assessment #2 | | |
| | Practice assessment #3 | | |
| | Timed mock | | |
| | **DP-800 exam** | | |

## Resources

- [Official study guide](https://learn.microsoft.com/credentials/certifications/resources/study-guides/dp-800)
- [Free practice assessment](https://aka.ms/DP800-PA)
- [Exam sandbox](https://aka.ms/examdemo)
