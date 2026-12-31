# M5-02 solution · Isolation levels, blocking and deadlocks

## Table of contents

- [Initial Setup](#initial-setup)
- [Task 1 - Create the concurrency fixture](#task-1---create-the-concurrency-fixture)
- [Task 2 - Reproduce blocking and dirty reads](#task-2---reproduce-blocking-and-dirty-reads)
- [Task 3 - Diagnose blocking](#task-3---diagnose-blocking)
- [Task 4 - Demonstrate non-repeatable reads and phantoms](#task-4---demonstrate-non-repeatable-reads-and-phantoms)
- [Task 5 - Demonstrate row versioning and snapshot conflict](#task-5---demonstrate-row-versioning-and-snapshot-conflict)
- [Task 6 - Reproduce and resolve deadlock](#task-6---reproduce-and-resolve-deadlock)

## Initial Setup

Local disposable Dp800Concurrency database; three independent windows A, B and C.

Use a separate disposable database named Dp800Concurrency so the database-wide isolation switches do not interrupt other labs. Open two independent query windows A and B plus a monitoring window C. Execute only the indicated batches and keep the same connections open. The database-option steps disconnect other sessions from Dp800Concurrency. Save the A and B batches as `session-a.sql` and `session-b.sql` with task headings so you can replay the exercise in order.

## Task 1 - Create the concurrency fixture

Run from an administrative connection. Start with locking READ COMMITTED.

~~~sql
USE master;
IF DB_ID(N'Dp800Concurrency') IS NULL CREATE DATABASE Dp800Concurrency;
GO
ALTER DATABASE Dp800Concurrency SET READ_COMMITTED_SNAPSHOT OFF WITH ROLLBACK IMMEDIATE;
ALTER DATABASE Dp800Concurrency SET ALLOW_SNAPSHOT_ISOLATION ON;
GO
USE Dp800Concurrency;
DROP TABLE IF EXISTS dbo.ConcurrencyAccount;
CREATE TABLE dbo.ConcurrencyAccount (Id int PRIMARY KEY, Balance int NOT NULL);
INSERT dbo.ConcurrencyAccount VALUES (1, 100), (2, 200);
~~~

## Task 2 - Reproduce blocking and dirty reads

A, hold an uncommitted write.

~~~sql
USE Dp800Concurrency;
SELECT @@SPID AS SessionA;
BEGIN TRAN;
UPDATE dbo.ConcurrencyAccount SET Balance = 999 WHERE Id = 1;
~~~

B, observe the dirty value 999, then run the second query and leave it blocked.

~~~sql
USE Dp800Concurrency;
SELECT @@SPID AS SessionB;
SET TRANSACTION ISOLATION LEVEL READ UNCOMMITTED;
SELECT Balance FROM dbo.ConcurrencyAccount WHERE Id = 1;
SET TRANSACTION ISOLATION LEVEL READ COMMITTED;
SELECT Balance FROM dbo.ConcurrencyAccount WHERE Id = 1;
~~~

## Task 3 - Diagnose blocking

C, inspect blocking while B waits. Server-wide DMVs on SQL Server 2025 require the applicable server performance or security state permissions.

~~~sql
USE Dp800Concurrency;
SELECT session_id, blocking_session_id, wait_type, wait_resource
FROM sys.dm_exec_requests WHERE blocking_session_id > 0;
SELECT request_session_id, resource_type, resource_description, request_mode, request_status
FROM sys.dm_tran_locks WHERE resource_database_id = DB_ID();
SELECT session_id, blocking_session_id, wait_type, resource_description
FROM sys.dm_os_waiting_tasks WHERE blocking_session_id > 0;
~~~

In A run `ROLLBACK;`. B then returns 100.

## Task 4 - Demonstrate non-repeatable reads and phantoms

For each round, reset from A with `UPDATE dbo.ConcurrencyAccount SET Balance=100 WHERE Id=1; DELETE dbo.ConcurrencyAccount WHERE Id=3;`. In B use READ COMMITTED for round 1 and SERIALIZABLE for round 2.

~~~sql
-- B, start and read.
SET TRANSACTION ISOLATION LEVEL READ COMMITTED; -- Change to SERIALIZABLE for round 2.
BEGIN TRAN;
SELECT Balance FROM dbo.ConcurrencyAccount WHERE Id = 1;
SELECT Id FROM dbo.ConcurrencyAccount WHERE Id BETWEEN 1 AND 3 ORDER BY Id;
~~~

~~~sql
-- A, independently update and insert. Run the statements together under READ COMMITTED.
UPDATE dbo.ConcurrencyAccount SET Balance = 110 WHERE Id = 1;
INSERT dbo.ConcurrencyAccount VALUES (3, 300);
~~~

~~~sql
-- B, repeat the reads and release locks.
SELECT Balance FROM dbo.ConcurrencyAccount WHERE Id = 1;
SELECT Id FROM dbo.ConcurrencyAccount WHERE Id BETWEEN 1 AND 3 ORDER BY Id;
COMMIT;
~~~

In round 1, B sees 110 and the new Id 3. In round 2, A's update waits, so B sees the original values. To show the range lock independently, reset and repeat round 2 with A executing only the insert. B's final COMMIT releases the locks in each case.

## Task 5 - Demonstrate row versioning and snapshot conflict

From C, run `USE master; ALTER DATABASE Dp800Concurrency SET READ_COMMITTED_SNAPSHOT ON WITH ROLLBACK IMMEDIATE;`. Reconnect A and B, reset Id 1 to 100 and repeat the uncommitted update in A. In B set READ COMMITTED and select Id 1. It returns the last committed 100 immediately. Roll back A. Writers can still block other writers.

For SNAPSHOT, B establishes a snapshot by reading before A commits a change.

~~~sql
-- B
SET TRANSACTION ISOLATION LEVEL SNAPSHOT;
BEGIN TRAN;
SELECT Balance FROM dbo.ConcurrencyAccount WHERE Id = 1;
~~~

~~~sql
-- A (autocommit)
UPDATE dbo.ConcurrencyAccount SET Balance = Balance + 1 WHERE Id = 1;
~~~

~~~sql
-- B
BEGIN TRY
    UPDATE dbo.ConcurrencyAccount SET Balance = Balance + 10 WHERE Id = 1;
    COMMIT;
END TRY
BEGIN CATCH
    IF XACT_STATE() <> 0 ROLLBACK;
    IF ERROR_NUMBER() <> 3960 THROW;
    SELECT ERROR_NUMBER() AS ExpectedConflict, ERROR_MESSAGE() AS Details;
END CATCH;
SET TRANSACTION ISOLATION LEVEL READ COMMITTED;
~~~

## Task 6 - Reproduce and resolve deadlock

Execute the first pair, then submit the two second updates without waiting for A's second statement to finish.

| Window | First batch | Second batch |
| --- | --- | --- |
| A | `SET DEADLOCK_PRIORITY LOW; BEGIN TRAN; UPDATE dbo.ConcurrencyAccount SET Balance += 1 WHERE Id = 1;` | `UPDATE dbo.ConcurrencyAccount SET Balance += 1 WHERE Id = 2; IF XACT_STATE() = 1 COMMIT;` |
| B | `SET DEADLOCK_PRIORITY NORMAL; BEGIN TRAN; UPDATE dbo.ConcurrencyAccount SET Balance += 1 WHERE Id = 2;` | `UPDATE dbo.ConcurrencyAccount SET Balance += 1 WHERE Id = 1; IF XACT_STATE() = 1 COMMIT;` |

A should get error 1205 and be rolled back. In C extract the latest graph from the SQL Server `system_health` target.

~~~sql
SET QUOTED_IDENTIFIER ON;
SELECT TOP (1) x.EventData.query('(data[@name="xml_report"]/value/deadlock)[1]') AS DeadlockGraph
FROM sys.dm_xe_sessions AS s
JOIN sys.dm_xe_session_targets AS t ON t.event_session_address = s.address
CROSS APPLY (SELECT CONVERT(xml, t.target_data) AS TargetXml) AS d
CROSS APPLY d.TargetXml.nodes('/RingBufferTarget/event[@name="xml_deadlock_report"]') AS x(EventData)
WHERE s.name = N'system_health' AND t.target_name = N'ring_buffer'
ORDER BY x.EventData.value('@timestamp', 'datetime2') DESC;
~~~

If the ring buffer returns no graph, read the current `system_health` event file. A newly generated event may take a few seconds to appear. Run this batch again after the flush if needed.

~~~sql
SET QUOTED_IDENTIFIER ON;
DECLARE @EventFile nvarchar(4000) = (
    SELECT CONVERT(xml, t.target_data).value('(/EventFileTarget/File/@name)[1]', 'nvarchar(4000)')
    FROM sys.dm_xe_sessions AS s
    JOIN sys.dm_xe_session_targets AS t ON t.event_session_address = s.address
    WHERE s.name = N'system_health' AND t.target_name = N'event_file');
SELECT TOP (1) timestamp_utc,
       CAST(event_data AS xml).query('(event/data[@name="xml_report"]/value/deadlock)[1]') AS DeadlockGraph
FROM sys.fn_xe_file_target_read_file(@EventFile, NULL, NULL, NULL)
WHERE object_name = N'xml_deadlock_report'
ORDER BY timestamp_utc DESC;
~~~

Save the XML document containing the deadlock as `deadlock.xdl`. Use the event timestamp and process list to identify this exercise's graph. If the file rolled over, open the `system_health` event files in SSMS and filter to `xml_deadlock_report`. Match `victim-list/victimProcess/@id` to the process list and confirm its SPID. Set A's priority back to NORMAL. Fix the cycle by acquiring both keys in the same order in both transactions and rerunning the test. A can still wait for B, or vice versa, but the reversed lock order is gone.

| Level | Dirty read | Non-repeatable read / phantom | Read/write behavior in this lab | SQL Server 2025 CU11 result |
| --- | --- | --- | --- | --- |
| READ UNCOMMITTED | Possible | Possible / possible | Reader reads uncommitted changes | Read 999 before rollback |
| READ COMMITTED, locks | Prevented | Possible / possible | Reader can wait for writer | Waited, then read 100. Repeated reads saw a changed balance and new row |
| REPEATABLE READ | Prevented | Prevented / possible | Holds read locks until commit | Reference behavior |
| SERIALIZABLE | Prevented | Prevented / prevented | Holds key/range locks until commit | Insert waited. Repeated reads returned the original rows |
| READ COMMITTED, RCSI | Prevented | Possible / possible between statements | Reads committed statement versions | Read 100 while the writer still held its transaction |
| SNAPSHOT | Prevented | Prevented / prevented | Reads transaction versions. Conflicting writes can fail with 3960 | Conflicting UPDATE returned 3960 |

In the Docker run, the LOW-priority connection received error 1205 and its victim appeared in the `system_health` graph.
