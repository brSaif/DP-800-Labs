-- Table of contents
-- Initial Setup
-- Task 1 - Implement embedding refresh
-- Task 2 - Compare change mechanisms

-- Initial Setup
-- M8-03 shared solution. Azure SQL dp800-ai or local Dp800AiLocal after M8-02.
-- The trigger invalidates changed source text. A five-minute refresh schedule
-- refreshes pending rows. Model calls stay outside the original edit transaction.

-- Task 1 - Implement embedding refresh
CREATE OR ALTER TRIGGER sales.tr_InvalidateProductEmbedding ON sales.Product
AFTER UPDATE AS
BEGIN
    SET NOCOUNT ON;
    IF NOT (UPDATE(Name) OR UPDATE(Description) OR UPDATE(Category)) RETURN;

    UPDATE p SET Embedding = NULL
    FROM sales.Product AS p
    JOIN inserted AS i ON i.ProductId = p.ProductId
    JOIN deleted AS d ON d.ProductId = i.ProductId
    WHERE p.Embedding IS NOT NULL AND EXISTS
    (
        SELECT CONVERT(varbinary(max), i.Name), CONVERT(varbinary(max), i.Description),
               CONVERT(varbinary(max), i.Category)
        EXCEPT
        SELECT CONVERT(varbinary(max), d.Name), CONVERT(varbinary(max), d.Description),
               CONVERT(varbinary(max), d.Category)
    );
END;
GO
CREATE OR ALTER PROCEDURE sales.usp_RefreshProductEmbeddings @BatchSize int = 20 AS
BEGIN
    SET NOCOUNT ON;
    IF @BatchSize IS NULL OR @BatchSize NOT BETWEEN 1 AND 100
        THROW 50030, 'Use a batch size from 1 through 100.', 1;
    IF @@TRANCOUNT <> 0 THROW 50031, 'Run the refresh in autocommit.', 1;

    DECLARE @Id int, @Version binary(8), @Text nvarchar(2000), @Embedding vector(1536);
    DECLARE pending CURSOR LOCAL STATIC READ_ONLY FOR
        SELECT TOP (@BatchSize) ProductId, SourceVersion, CONCAT(Name, N'. ', Description, N' Category: ', Category)
        FROM sales.Product WHERE Embedding IS NULL ORDER BY ProductId;

    OPEN pending;
    FETCH NEXT FROM pending INTO @Id, @Version, @Text;
    WHILE @@FETCH_STATUS = 0
    BEGIN
        SET @Embedding = AI_GENERATE_EMBEDDINGS(@Text USE MODEL Dp800Embeddings);
        UPDATE sales.Product SET Embedding = @Embedding
        WHERE ProductId = @Id AND SourceVersion = @Version AND Embedding IS NULL;
        FETCH NEXT FROM pending INTO @Id, @Version, @Text;
    END;
    CLOSE pending;
    DEALLOCATE pending;
END;
GO

/*
Scheduling on Azure SQL Database:
For local SQL Server, skip the Azure steps and follow 03-maintenance.local-agent.sql
after running this file. The demo below creates a pending vector for that job to refresh.
1. Provision an Elastic Job agent with a separate job database and a user-assigned
   identity. Add dp800-ai as a database target in a target group (Dp800Targets).
2. As Azure SQL admin in dp800-ai:
      CREATE USER [dp800-job-identity] FROM EXTERNAL PROVIDER;
      GRANT EXECUTE ON OBJECT::sales.usp_RefreshProductEmbeddings TO [dp800-job-identity];
      GRANT EXECUTE ON EXTERNAL MODEL::Dp800Embeddings TO [dp800-job-identity];
   The model uses the logical server identity configured in M8-01.
   https://learn.microsoft.com/sql/t-sql/statements/create-external-model-transact-sql
3. In the agent's job database (the identity is configured on the agent):
      EXEC jobs.sp_add_job @job_name = N'Dp800RefreshEmbeddings',
         @enabled = 1, @schedule_interval_type = N'Minutes', @schedule_interval_count = 5;
      EXEC jobs.sp_add_jobstep @job_name = N'Dp800RefreshEmbeddings',
         @command = N'EXEC sales.usp_RefreshProductEmbeddings @BatchSize = 20;',
         @target_group_name = N'Dp800Targets', @retry_attempts = 3;
4. Observe jobs.job_executions. Track pending row counts and alert on repeated failure.
   A failed model request leaves its row pending. A concurrent text edit wins the
   rowversion check. Multiple workers may issue duplicate requests but only a matching
   row version receives the result. Keep one scheduled worker for this small lab.
*/
DECLARE @DemoProduct int = (SELECT MIN(ProductId) FROM sales.Product);
-- Verify before/after content with a fixed ID and wait for the scheduled run.
SELECT ProductId, Description, Embedding FROM sales.Product WHERE ProductId = @DemoProduct;
UPDATE sales.Product SET Description = CASE
    WHEN Description = N'Waterproof touring accessory with a revised mounting guide.'
        THEN N'Waterproof touring accessory with a revised care guide.'
    ELSE N'Waterproof touring accessory with a revised mounting guide.' END
WHERE ProductId = @DemoProduct;
SELECT ProductId, Description, IIF(Embedding IS NULL, 1, 0) AS Pending
FROM sales.Product WHERE ProductId = @DemoProduct;
-- Repeat the last SELECT after the scheduled job. Expected Pending: 1, then 0.


-- Task 2 - Compare change mechanisms
/*
Method                    | Latency             | Cost/coupling                         | Failure handling
Trigger + job (this lab)  | Schedule interval   | Local writes + job + model calls      | Pending rows survive failure
Change Tracking + worker  | Poll interval       | Keys/version polling + worker         | Checkpoint; resync if retention elapsed
Functions SQL trigger     | Poll + function     | Change Tracking + Functions billing   | Idempotent processing and retry monitoring
Logic Apps                | Connector cadence   | Workflow actions + connector          | Workflow retries and run history
CDC                       | Capture + poll      | Log capture, storage + consumer        | Durable offsets and retention monitoring
Change Event Streaming    | Near real time      | Broker + stream consumer              | Consumer offsets, retries and deduplication
Foundry ingestion/indexer | Schedule/trigger    | External index, ingestion + model     | Monitor index runs and reprocess failed items
*/
