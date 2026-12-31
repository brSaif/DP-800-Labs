-- Table of contents
-- Initial Setup
-- Task 1 - Configure Query Store
-- Task 2 - Create workload and run baseline reports
-- Task 3 - Diagnose performance
-- Task 4 - Optimize the same reports
-- Task 5 - Record evidence and configuration recommendations
-- Task 6 - Inspect Azure Query Performance Insight

-- Initial Setup
-- M5-01 solution. Run once against the disposable AdventureWorks2022 restore.
-- Enable actual plans. Use the same session and capture IO and TIME for each labeled query.
USE AdventureWorks2022;
GO

-- Task 1 - Configure Query Store
ALTER DATABASE AdventureWorks2022 SET QUERY_STORE = ON
    (OPERATION_MODE = READ_WRITE, QUERY_CAPTURE_MODE = AUTO);
SELECT actual_state_desc, query_capture_mode_desc FROM sys.database_query_store_options;

-- Disable PSP in this disposable database to reproduce a single reused plan.
SELECT value AS OriginalPspSetting INTO #Dp800PerfSettings
FROM sys.database_scoped_configurations WHERE name = N'PARAMETER_SENSITIVE_PLAN_OPTIMIZATION';
ALTER DATABASE SCOPED CONFIGURATION SET PARAMETER_SENSITIVE_PLAN_OPTIMIZATION = OFF;
GO

-- Task 2 - Create workload and run baseline reports
CREATE TABLE dbo.Dp800PerfOrders
(
    OrderId int NOT NULL PRIMARY KEY,
    OrderDate date NOT NULL,
    CustomerId int NOT NULL,
    Amount decimal(12,2) NOT NULL,
    Payload char(200) NOT NULL
);
INSERT dbo.Dp800PerfOrders (OrderId, OrderDate, CustomerId, Amount, Payload)
SELECT value, DATEADD(day, value % 730, CONVERT(date, '20240101')),
       CASE WHEN value <= 199990 THEN 1 ELSE 2 END, value % 1000, 'fixture'
FROM GENERATE_SERIES(1, 200000);
CREATE INDEX IX_Dp800Perf_Date ON dbo.Dp800PerfOrders (OrderDate);
CREATE INDEX IX_Dp800Perf_Customer ON dbo.Dp800PerfOrders (CustomerId);
GO
CREATE OR ALTER PROCEDURE dbo.usp_Dp800PerfSkew @CustomerId int AS
BEGIN
    SET NOCOUNT ON;
    SELECT SUM(Amount) AS TotalAmount /* DP800_SKEW */
    FROM dbo.Dp800PerfOrders WHERE CustomerId = @CustomerId;
END;
GO

-- AUTO can skip inexpensive lab queries. Capture ALL briefly for a repeatable exercise.
ALTER DATABASE AdventureWorks2022 SET QUERY_STORE (QUERY_CAPTURE_MODE = ALL);
GO
SET STATISTICS IO, TIME ON;
-- Date expression keeps the index from seeking on a range spanning the year.
SELECT COUNT_BIG(*) AS MatchingOrders /* DP800_DATE_BEFORE */
FROM dbo.Dp800PerfOrders WHERE YEAR(OrderDate) = 2025;

-- This range is selective but Amount is absent from the date index. Inspect key lookups.
SELECT SUM(Amount) AS TotalAmount /* DP800_COVER_BEFORE */
FROM dbo.Dp800PerfOrders WHERE OrderDate >= '20250510' AND OrderDate < '20250512';

-- Compile with 10 rows, then run with 199,990. Compare compiled and runtime parameters.
EXEC sys.sp_recompile N'dbo.usp_Dp800PerfSkew';
EXEC dbo.usp_Dp800PerfSkew @CustomerId = 2;
EXEC dbo.usp_Dp800PerfSkew @CustomerId = 1;
SET STATISTICS IO, TIME OFF;
GO

-- Task 3 - Diagnose performance
EXEC sys.sp_query_store_flush_db;

SELECT TOP (30) qs.execution_count,
       qs.total_logical_reads / NULLIF(qs.execution_count, 0) AS AverageReads,
       qs.total_elapsed_time / NULLIF(qs.execution_count, 0) AS AverageElapsedUs,
       s.StatementText
FROM sys.dm_exec_query_stats AS qs
CROSS APPLY sys.dm_exec_sql_text(qs.sql_handle) AS t
CROSS APPLY (VALUES (SUBSTRING(t.text, qs.statement_start_offset / 2 + 1,
    (CASE WHEN qs.statement_end_offset = -1 THEN DATALENGTH(t.text)
          ELSE qs.statement_end_offset END - qs.statement_start_offset) / 2 + 1))) AS s(StatementText)
WHERE s.StatementText LIKE '%/* DP800[_]%' AND s.StatementText NOT LIKE '%sys.dm_exec_query_stats%'
ORDER BY qs.total_logical_reads DESC;

SELECT q.query_id, p.plan_id, SUM(rs.count_executions) AS Executions,
       SUM(rs.avg_duration * rs.count_executions) / NULLIF(SUM(rs.count_executions), 0) AS AvgDurationUs,
       SUM(rs.avg_logical_io_reads * rs.count_executions) / NULLIF(SUM(rs.count_executions), 0) AS AvgReads,
       CAST(t.query_sql_text AS nvarchar(4000)) AS QueryText
FROM sys.query_store_query AS q
JOIN sys.query_store_query_text AS t ON t.query_text_id = q.query_text_id
JOIN sys.query_store_plan AS p ON p.query_id = q.query_id
JOIN sys.query_store_runtime_stats AS rs ON rs.plan_id = p.plan_id
WHERE t.query_sql_text LIKE '%/* DP800[_]%' AND t.query_sql_text NOT LIKE '%sys.query_store_query%'
GROUP BY q.query_id, p.plan_id, CAST(t.query_sql_text AS nvarchar(4000))
ORDER BY AvgReads DESC;
-- In SSMS, use Query Store > Top Resource Consuming Queries and Regressed Queries.
-- To see a change across time windows, run the before/after workload in distinct
-- Query Store aggregation intervals. A single changed parameter is not itself a new plan.
GO

-- Task 4 - Optimize the same reports

SET STATISTICS IO, TIME ON;
SELECT COUNT_BIG(*) AS MatchingOrders /* DP800_DATE_AFTER */
FROM dbo.Dp800PerfOrders WHERE OrderDate >= '20250101' AND OrderDate < '20260101';
SET STATISTICS IO, TIME OFF;

CREATE INDEX IX_Dp800Perf_Date ON dbo.Dp800PerfOrders (OrderDate)
    INCLUDE (Amount) WITH (DROP_EXISTING = ON);
SET STATISTICS IO, TIME ON;
SELECT SUM(Amount) AS TotalAmount /* DP800_COVER_AFTER */
FROM dbo.Dp800PerfOrders WHERE OrderDate >= '20250510' AND OrderDate < '20250512';
SET STATISTICS IO, TIME OFF;

DECLARE @SkewQueryId bigint =
(
    SELECT TOP (1) q.query_id
    FROM sys.query_store_query AS q
    JOIN sys.query_store_query_text AS qt ON qt.query_text_id = q.query_text_id
    WHERE q.object_id = OBJECT_ID(N'dbo.usp_Dp800PerfSkew') AND qt.query_sql_text LIKE '%DP800_SKEW%'
    ORDER BY q.last_execution_time DESC
);
IF @SkewQueryId IS NULL
    THROW 50020, 'Run the skew calls and confirm Query Store is writable.', 1;
EXEC sys.sp_query_store_set_hints @query_id = @SkewQueryId,
    @query_hints = N'OPTION (OPTIMIZE FOR UNKNOWN)';
SET STATISTICS IO, TIME ON;
EXEC dbo.usp_Dp800PerfSkew @CustomerId = 1;
EXEC dbo.usp_Dp800PerfSkew @CustomerId = 2;
SET STATISTICS IO, TIME OFF;
SELECT query_hint_text, last_query_hint_failure_reason_desc
FROM sys.query_store_query_hints WHERE query_id = @SkewQueryId;
EXEC sys.sp_query_store_clear_hints @query_id = @SkewQueryId;
ALTER DATABASE AdventureWorks2022 SET QUERY_STORE (QUERY_CAPTURE_MODE = AUTO);
IF EXISTS (SELECT 1 FROM #Dp800PerfSettings WHERE CONVERT(int, OriginalPspSetting) = 1)
    ALTER DATABASE SCOPED CONFIGURATION SET PARAMETER_SENSITIVE_PLAN_OPTIMIZATION = ON;
DROP TABLE #Dp800PerfSettings;
GO


-- Task 5 - Record evidence and configuration recommendations
/*
Save each actual plan as plans/date-before.sqlplan, date-after.sqlplan,
cover-before.sqlplan, cover-after.sqlplan, skew-before.sqlplan and skew-after.sqlplan
using Save Execution Plan As in SSMS. Record several warm runs with the same
inputs. The skew comparison uses CustomerId = 1 for both measurements.

SQL Server 2025 CU11 Docker sample. Reads are logical pages. Times are CPU/elapsed ms.
Fix                | Before reads/CPU/elapsed | After reads/CPU/elapsed | Plan change to inspect
Date range rewrite | 325 / 19 / 19            | 164 / 8 / 7             | Range seek possible
Covering index     | 1690 / 2 / 1             | 5 / 1 / 0               | Key lookup removed
Query Store hint   | 600319 / 196 / 197       | 899 / 165 / 233         | Scan favored for large input
The skew hint cut logical reads but wall time was slower in this sample. Repeat and
compare both parameter values before keeping a hint. This script clears it.

For OLTP, begin with a topology-aware MAXDOP and check CPU and waits under load.
Use compat 170 after plan-regression testing to benefit from IQP, including PSP,
and keep Query Store for observed regressions. Use RCSI when statement-level
consistent reads meet the application contract and watch version-store pressure.
Evaluate ADR for rollback and recovery time with enough persistent version storage.
Optimized locking reduces retained row/page locks. Check platform prerequisites
and validate concurrency, especially under RCSI and the application's write patterns.
*/

-- Task 6 - Inspect Azure Query Performance Insight
/*
Connect separately to dp800-ai after M4-03. Run the following as the Azure lab admin.
SELECT actual_state_desc, query_capture_mode_desc FROM sys.database_query_store_options;
-- If AUTO omits this inexpensive query, temporarily use ALL and restore the original mode later.
ALTER DATABASE CURRENT SET QUERY_STORE = ON (OPERATION_MODE = READ_WRITE, QUERY_CAPTURE_MODE = ALL);
GO
SELECT CustomerId, COUNT_BIG(*) AS OrderCount FROM securitydemo.[Order] GROUP BY CustomerId;
GO 10
EXEC sys.sp_query_store_flush_db;

In Azure portal, open the database's Query Performance Insight. Select the time
interval covering the workload and inspect the top CPU, duration and execution-count
queries. Select the matching query to view its text and resource history. Allow time
for collection/aggregation; Query Performance Insight uses Query Store, so it can
omit uncaptured queries. Restore the prior Query Store settings (normally AUTO).
https://learn.microsoft.com/azure/azure-sql/database/query-performance-insight-use
*/
