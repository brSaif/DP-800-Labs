# Isolation levels, blocking and deadlocks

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

Complete the tasks in order and record actual results under each task.

## Task 1 - Create the concurrency fixture

Create disposable Dp800Concurrency with locking READ COMMITTED and snapshot isolation allowed. Create dbo.ConcurrencyAccount (Id unique, Balance required) and seed (1,100),(2,200). Save session-a.sql and session-b.sql scripts for replay.

**Verification results**

- [ ] Completed and evidence recorded.

## Task 2 - Reproduce blocking and dirty reads

In A hold an uncommitted update of balance 1 to 999. In B read at READ UNCOMMITTED then READ COMMITTED, leaving the latter blocked. Record observed dirty value.

**Verification results**

- [ ] Completed and evidence recorded.

## Task 3 - Diagnose blocking

While B waits, use sys.dm_exec_requests, sys.dm_tran_locks and sys.dm_os_waiting_tasks in C to identify blocker, blocked session, wait type and resource/lock modes. Roll back A; verify B reads 100.

**Verification results**

- [ ] Completed and evidence recorded.

## Task 4 - Demonstrate non-repeatable reads and phantoms

In B read balance of ID 1 and IDs 1–3 inside READ COMMITTED transaction. In A commit balance 110 and insert (3,300); repeat B reads. Reset and repeat with SERIALIZABLE, separately testing range insert if needed; document waits and stable reads.

**Verification results**

- [ ] Completed and evidence recorded.

## Task 5 - Demonstrate row versioning and snapshot conflict

Enable RCSI on disposable database and repeat blocking test; B must immediately see committed 100. Then establish B SNAPSHOT transaction, let A commit an update to ID 1, attempt B update; record error 3960 and roll back.

**Verification results**

- [ ] Completed and evidence recorded.

## Task 6 - Reproduce and resolve deadlock

In two transactions update IDs 1 and 2 in opposite order, set A deadlock priority LOW. Capture error 1205, extract system_health graph to deadlock.xdl, identify victim SPID and rerun using consistent lock order. Complete isolation-level table showing dirty/non-repeatable/phantom reads, blocking behavior and actual observations.

**Verification results**

- [ ] Completed and evidence recorded.
