# M6-01 solution · SDK-style SQL projects

## Table of contents

- [Initial Setup](#initial-setup)
- [Task 1 - Create, import and build SQL project](#task-1---create-import-and-build-sql-project)
- [Task 2 - Add reference data and publish](#task-2---add-reference-data-and-publish)
- [Task 3 - Rename a column and detect drift](#task-3---rename-a-column-and-detect-drift)

## Initial Setup

Scratch branch, local Dp800Lab after M1-01 and M2-04, .NET SDK and SqlPackage.

Use a scratch branch and a clean local Dp800Lab containing the M1-01 and M2-04 solutions. If the database already contains the later labs' credentials, users or runtime-only objects, recreate the two-lab baseline in a separate local instance before importing. Source control should contain one declarative definition per object.

## Task 1 - Create, import and build SQL project

~~~bash
dotnet new install Microsoft.Build.Sql.Templates
dotnet new sqlproj -n Dp800Lab -o src
dotnet tool install --global microsoft.sqlpackage
~~~

In VS Code SQL Database Projects, import the SQL definitions from the connected Dp800Lab into the SDK project. An alternative is to extract a SQL project and copy its object definition files into the generated SDK directory.

~~~bash
# DP800_LOCAL_CONN targets the local Dp800Lab. Keep it out of shell history and source control.
sqlpackage /Action:Extract "/SourceConnectionString:$DP800_LOCAL_CONN" \
  /TargetFile:./dp800-extract /p:ExtractTarget=SqlProject
dotnet build src/Dp800Lab.sqlproj -c Release
~~~

Use a SQL Server 2025 target platform (Sql170) for the local project. Keep the generated SDK version pinned. Review the extracted filegroup, users, permissions and credentials before committing. Use a compatible Azure SQL test database and the Azure SQL target platform (SqlAzureV12) when preparing the Azure release build. Test platform-specific objects explicitly.

## Task 2 - Add reference data and publish

Add a declarative file for the table.

~~~sql
CREATE TABLE sales.OrderStatus
(
    StatusCode varchar(12) NOT NULL CONSTRAINT PK_OrderStatus PRIMARY KEY,
    DisplayName nvarchar(40) NOT NULL
);
~~~

Save the idempotent seed as `src/Scripts/PostDeployment/seed-reference-data.sql`.

~~~sql
MERGE sales.OrderStatus WITH (HOLDLOCK) AS dst
USING (VALUES ('NEW', N'New'), ('SHIPPED', N'Shipped'), ('CANCELLED', N'Cancelled'))
    AS src(StatusCode, DisplayName)
ON dst.StatusCode = src.StatusCode
WHEN MATCHED AND dst.DisplayName <> src.DisplayName
    THEN UPDATE SET DisplayName = src.DisplayName
WHEN NOT MATCHED BY TARGET
    THEN INSERT (StatusCode, DisplayName) VALUES (src.StatusCode, src.DisplayName);
~~~

Save `src/PostDeploy.sql` with `:r .\Scripts\PostDeployment\seed-reference-data.sql`. Add this item group to the SQL project so the seed is packaged once as post-deployment content.

~~~xml
<ItemGroup>
  <PostDeploy Include="PostDeploy.sql" />
  <Build Remove="Scripts/PostDeployment/**/*.sql" />
  <None Include="Scripts/PostDeployment/**/*.sql" />
</ItemGroup>
~~~

Put these settings in `src/local.publish.xml`. Supply the connection at runtime.

~~~xml
<Project xmlns="http://schemas.microsoft.com/developer/msbuild/2003">
  <PropertyGroup>
    <BlockOnPossibleDataLoss>True</BlockOnPossibleDataLoss>
    <DropObjectsNotInSource>False</DropObjectsNotInSource>
    <RegisterDataTierApplication>True</RegisterDataTierApplication>
  </PropertyGroup>
</Project>
~~~

A build and deploy from a clean clone with the SDK, SQL Server, SqlPackage and the local connection configured:

~~~bash
dotnet build src/Dp800Lab.sqlproj -c Release && \
  sqlpackage /Action:Publish /SourceFile:src/bin/Release/Dp800Lab.dacpac \
    /Profile:src/local.publish.xml "/TargetConnectionString:$DP800_LOCAL_CONN"
~~~

Run that command twice. The three status rows should remain unique with their expected labels.

## Task 3 - Rename a column and detect drift

1. Deploy the first version with `DisplayName`. Rename it to `StatusName` using SSDT **Refactor → Rename**. Update the seed's destination column and references, including references in the post-deployment script if the editor skipped it. Commit the generated `.refactorlog` plus the project change. Ensure the project contains `<RefactorLog Include="Dp800Lab.refactorlog" />`.
2. Rebuild. Preview the change with `/Action:Script` or `/Action:DeployReport`. Check that the plan preserves values through a rename and publish. Query `sales.OrderStatus.StatusName` after deployment.
3. In the disposable database run `ALTER TABLE sales.OrderStatus ADD TemporaryDrift int NULL;`. Compare the deploy report against the current database and the drift report against the last registered DAC baseline.

~~~bash
sqlpackage /Action:DeployReport /SourceFile:src/bin/Release/Dp800Lab.dacpac \
  /Profile:src/local.publish.xml "/TargetConnectionString:$DP800_LOCAL_CONN" /OutputPath:deploy-report.xml
sqlpackage /Action:DriftReport "/TargetConnectionString:$DP800_LOCAL_CONN" /OutputPath:drift-report.xml
~~~

With drops disabled in the profile, DeployReport can omit extra target objects. To confirm the extra column in the proposed diff, generate a report only with `/p:DropObjectsNotInSource=True`, and leave publication settings unchanged. DriftReport identifies the manual change since registration. Drop the temporary column in the disposable target after the check. [Refactor log](https://learn.microsoft.com/sql/tools/sql-database-projects/concepts/refactor-overview) · [DeployReport and DriftReport](https://learn.microsoft.com/sql/tools/sqlpackage/sqlpackage-deploy-drift-report)
