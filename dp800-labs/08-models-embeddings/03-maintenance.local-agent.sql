-- Table of contents
-- Initial Setup
-- Step 1 - Grant refresh permissions
-- Step 2 - Create the five-minute job
-- Step 3 - Enable and verify scheduled refresh
-- Step 4 - Pause maintenance before vector indexing

-- Initial Setup
-- Local SQL Server Agent companion to M8-03 Task 1.
-- Run as a lab administrator after creating sales.usp_RefreshProductEmbeddings
-- in Dp800AiLocal using 03-maintenance.solution.sql. Start SQL Server Agent first.
-- The job is created disabled so it does not call the model until intentionally enabled.
USE Dp800AiLocal;
GO
IF OBJECT_ID(N'sales.usp_RefreshProductEmbeddings', N'P') IS NULL
    THROW 50032, 'Complete the shared M8-03 trigger and refresh procedure first.', 1;
GO

-- Step 1 - Grant refresh permissions
IF DATABASE_PRINCIPAL_ID(N'Dp800EmbeddingJob') IS NULL
    CREATE USER Dp800EmbeddingJob WITHOUT LOGIN;
GRANT EXECUTE ON OBJECT::sales.usp_RefreshProductEmbeddings TO Dp800EmbeddingJob;
GRANT EXECUTE ON EXTERNAL MODEL::Dp800Embeddings TO Dp800EmbeddingJob;
GO

-- Step 2 - Create the five-minute job
USE msdb;
GO
IF NOT EXISTS (SELECT 1 FROM dbo.sysjobs WHERE name = N'Dp800LocalRefreshEmbeddings')
BEGIN
    DECLARE @JobId uniqueidentifier;
    EXEC dbo.sp_add_job @job_name = N'Dp800LocalRefreshEmbeddings', @enabled = 0, @job_id = @JobId OUTPUT;
    EXEC dbo.sp_add_jobstep @job_id = @JobId, @step_name = N'Refresh pending product vectors',
        @subsystem = N'TSQL', @database_name = N'Dp800AiLocal', @database_user_name = N'Dp800EmbeddingJob',
        @command = N'EXEC sales.usp_RefreshProductEmbeddings @BatchSize = 20;',
        @retry_attempts = 3, @retry_interval = 1;
    EXEC dbo.sp_add_jobschedule @job_id = @JobId, @name = N'Every five minutes',
        @freq_type = 4, @freq_interval = 1, @freq_subday_type = 4, @freq_subday_interval = 5;
    EXEC dbo.sp_add_jobserver @job_id = @JobId;
END;
GO

-- Step 3 - Enable and verify scheduled refresh
-- After updating a product using Task 1 in the shared solution, enable the job
-- and wait for a scheduled run. Observe pending=1 before it runs and 0 afterwards.
-- EXEC msdb.dbo.sp_update_job @job_name = N'Dp800LocalRefreshEmbeddings', @enabled = 1;

-- Job history and pending count. Check for failed requests and retry attempts.
SELECT TOP (10) h.run_date, h.run_time, h.run_status, h.message
FROM msdb.dbo.sysjobhistory AS h
JOIN msdb.dbo.sysjobs AS j ON j.job_id = h.job_id
WHERE j.name = N'Dp800LocalRefreshEmbeddings'
ORDER BY h.instance_id DESC;
GO
USE Dp800AiLocal;
GO
SELECT COUNT(*) AS PendingProducts FROM sales.Product WHERE Embedding IS NULL;

-- Step 4 - Pause maintenance before vector indexing
-- Before M9-02 on the older SQL Server 2025 DiskANN implementation, disable the job
-- and wait for any active execution to finish. Vector-indexed tables are read-only there.
-- EXEC msdb.dbo.sp_update_job @job_name = N'Dp800LocalRefreshEmbeddings', @enabled = 0;
-- Drop the vector index before enabling maintenance again; rebuild it after refresh.
