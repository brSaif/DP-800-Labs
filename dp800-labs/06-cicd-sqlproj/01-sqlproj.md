# SDK-style SQL project, reference data and drift

## Table of contents

- [Initial Setup](#initial-setup)
- [Task 1 - Create, import and build SQL project](#task-1---create-import-and-build-sql-project)
- [Task 2 - Add reference data and publish](#task-2---add-reference-data-and-publish)
- [Task 3 - Rename a column and detect drift](#task-3---rename-a-column-and-detect-drift)

## Initial Setup

Scratch branch, local Dp800Lab after M1-01 and M2-04, .NET SDK and SqlPackage.

Complete the tasks in order and record actual results under each task.

## Task 1 - Create, import and build SQL project

Install SDK-style SQL project template and SqlPackage; create src/Dp800Lab.sqlproj, import baseline schema with one declarative definition per object, target SQL Server 2025 and build Release DACPAC. Review platform-specific objects and credentials before committing.

**Verification results**

- [ ] Completed and evidence recorded.

## Task 2 - Add reference data and publish

Create sales.OrderStatus with unique StatusCode and required DisplayName. Put idempotent MERGE seed for NEW/New, SHIPPED/Shipped and CANCELLED/Cancelled in src/Scripts/PostDeployment/seed-reference-data.sql, register post-deploy script correctly. Add local.publish.xml with data-loss protection and DAC registration. Provide a single build/publish command using runtime connection; run twice and verify three unique rows.

**Verification results**

- [ ] Completed and evidence recorded.

## Task 3 - Rename a column and detect drift

Rename DisplayName to StatusName via refactorlog, update references and seed, preview deployment and verify values preserved. Manually add TemporaryDrift column to disposable target. Generate deploy-report.xml and drift-report.xml; explain difference and report the extra column. Remove temporary column afterwards.

**Verification results**

- [ ] Completed and evidence recorded.
