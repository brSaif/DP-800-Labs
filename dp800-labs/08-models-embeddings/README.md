# M8 · Models and embeddings

**Exam domain:** D3 Implement AI (25-30%)

Choose one of the following paths for M8–M10. Both create the same catalog objects and expose the same external model name `Dp800Embeddings` with 1,536-dimensional output. Keep each provider in its own database so vectors from different models are never mixed.

## Table of contents

- [Azure SQL and Azure OpenAI](#azure-sql-and-azure-openai)
- [Local SQL Server and Gemini](#local-sql-server-and-gemini)
- [Skills measured](#skills-measured-official-outline)
- [Labs](#labs)
- [Module completion](#done-with-this-module-when)

## Azure SQL and Azure OpenAI

Use Azure SQL Database `dp800-ai` with Entra-only authentication and managed identity. The free-tier database allowance is separate from model inference and the Elastic Job agent and job database used in M8-03. Run the original M8-01 solution, then the shared M8-02 and M8-03 solutions.

## Local SQL Server and Gemini

This second option uses SQL Server 2025 and the Gemini API through its OpenAI-compatible endpoints, as in the [follow-along practice](../../mslearn-sql-developer/TSQL.PRACTICE/follow-along-labs/SQLQuery_9.sql). It does not need Azure SQL, Azure OpenAI or an Elastic Job agent. It requires an authorized Gemini API key, outbound HTTPS connectivity and SQL Server 2025 with the relevant features installed.

1. Complete [local SQL Server setup](../00-setup/README.md). The local AI setup creates `Dp800AiLocal`, separate from `Dp800Lab` and Azure's `dp800-ai`.
2. Obtain a Gemini API key from [Google AI Studio](https://aistudio.google.com/). Model requests may consume quota and incur charges. Use the synthetic lab data only.
3. From the `dp800-labs` directory, run the following PowerShell commands using the installed Windows instance. Enter a strong master-key password without apostrophes, and supply the Gemini key when prompted. Neither value is passed as a command-line argument or written to the repository.

```powershell
$env:GeminiApiKey = [System.Net.NetworkCredential]::new('', (Read-Host 'Gemini API key' -AsSecureString)).Password
$env:LabMasterKeyPassword = [System.Net.NetworkCredential]::new('', (Read-Host 'Local database master key password' -AsSecureString)).Password
try {
    sqlcmd -S 'localhost\MSSQLSERVER2025' -E -C -b -i './08-models-embeddings/01-external-model.local.solution.sql'
    if ($LASTEXITCODE -ne 0) { throw 'Gemini model setup failed.' }
} finally {
    Remove-Item Env:GeminiApiKey, Env:LabMasterKeyPassword -ErrorAction SilentlyContinue
}
```

For Docker, use its mapped SQL Server address (`localhost,1433`) and `-U sa` instead of Windows authentication (`-E`). Supply the password through the normal `sqlcmd` prompt. Full-text search in M9 also requires the full-text component, so the installed Windows instance is the simplest route for all three modules.

The [local M8-01 solution](01-external-model.local.solution.sql) enables the required preview features and external REST invocation, registers the Gemini credentials and model, and checks the actual vector dimensions. The script preserves existing model and credential definitions. Rotate credentials with `ALTER DATABASE SCOPED CREDENTIAL` if the API key changes. Keep the master-key password securely recorded for recovery.

4. Connect a query window directly to `Dp800AiLocal`. Run the **same** M8-02 and M8-03 SQL scripts as the Azure path; their table schema, chunks, trigger and embedding procedure are provider-independent.
5. For the M8-03 schedule, start SQL Server Agent for your instance using SQL Server Configuration Manager (on Docker, enable the supported `MSSQL_AGENT_ENABLED=true` container setting). Run [the local Agent companion](03-maintenance.local-agent.sql) after the shared M8-03 solution. Enable its job, observe the pending product becoming refreshed, then disable the job before M9-02. The companion contains the exact job setup and history queries. On the earlier SQL Server 2025 vector index implementation, the indexed catalog is read-only until the vector index is dropped.
6. Continue to the [local search path](../09-intelligent-search/README.md#local-sql-server-and-gemini) and [local RAG solution](../10-rag/README.md#local-sql-server-and-gemini).

The local model uses the public Gemini API, not a locally hosted inference server. The 1,536-dimensional `gemini-embedding-001` model is compatible with these scripts. Preserve the chosen model and vector dimensions across ingestion and retrieval. [Gemini OpenAI compatibility](https://ai.google.dev/gemini-api/docs/openai) · [Gemini embedding documentation](https://ai.google.dev/gemini-api/docs/embeddings)

## Skills measured (official outline)

- Evaluate external models: multimodal, multilanguage, sizes, structured output
- Create and manage external models
- Choose an embedding maintenance method
- Identify which columns to include in embeddings
- Design and implement chunks for embeddings
- Generate embeddings

## Labs

- [ ] **M8-01** · Fri Dec 11 · [`01-external-model.sql`](01-external-model.sql) ([Azure solution](01-external-model.solution.sql), [local Gemini solution](01-external-model.local.solution.sql)) · External models
- [ ] **M8-02** · Fri Dec 11 · [`02-chunk-embed.sql`](02-chunk-embed.sql) ([solution](02-chunk-embed.solution.sql)) · Columns, chunking and generating embeddings
- [ ] **M8-03** · Fri Dec 11 · [`03-maintenance.sql`](03-maintenance.sql) ([shared solution](03-maintenance.solution.sql), [local Agent schedule](03-maintenance.local-agent.sql)) · Keeping embeddings fresh

## Done with this module when

- [ ] Every task in each lab is completed and its verification evidence is recorded
- [ ] [`cheatsheets/08-models-embeddings.md`](../cheatsheets/08-models-embeddings.md) is filled in
- [ ] 10+ cards in [`flashcards/08-models-embeddings.csv`](../flashcards/08-models-embeddings.csv)
