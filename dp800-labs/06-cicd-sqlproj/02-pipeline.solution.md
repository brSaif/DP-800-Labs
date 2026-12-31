# M6-02 solution · Tests and GitHub Actions

## Table of contents

- [Initial Setup](#initial-setup)
- [Task 1 - Write and run procedure unit tests](#task-1---write-and-run-procedure-unit-tests)
- [Task 2 - Create CI and deployment workflow](#task-2---create-ci-and-deployment-workflow)
- [Task 3 - Configure approvals and resolve a conflict](#task-3---configure-approvals-and-resolve-a-conflict)

## Initial Setup

Complete M6-01; use exercise branch, local SQL Server and GitHub repository settings.

Use the M6-01 project. The example uses `main` for release triggers and branch controls; substitute the actual default branch consistently if your repository differs. The SQL test runs use a disposable SQL Server 2025 Developer service, with the pre-RLS M1-01/M2-04 schema. Include tests only in the test database.

## Task 1 - Write and run procedure unit tests

Pin the official tSQLt distribution in CI to an approved archive with its SHA-256 digest. Use a release supporting the `NoTransaction` annotation. Install `PrepareServer.sql` in `master` and `tSQLt.class.sql` in the test database. The procedure owns its transaction when invoked without an ambient transaction, so these tests use the annotation and an explicit cleanup procedure. [tSQLt installation](https://tsqlt.org/user-guide/quick-start/) · [tSQLt releases](https://tsqlt.org/category/release-notes/)

Save the following as `tests/PlaceOrderTests.sql`. All three tests use a synthetic, uniquely identifiable customer and product.

~~~sql
SET ANSI_NULLS, ANSI_PADDING, ANSI_WARNINGS, ARITHABORT, CONCAT_NULL_YIELDS_NULL, QUOTED_IDENTIFIER ON;
SET NUMERIC_ROUNDABORT OFF;
GO
EXEC tSQLt.NewTestClass N'PlaceOrderTests';
GO
CREATE PROCEDURE PlaceOrderTests.CleanUp AS
BEGIN
    DELETE a FROM sales.OrderAudit AS a
    JOIN sales.[Order] AS o ON o.OrderId = a.OrderId
    JOIN sales.Customer AS c ON c.CustomerId = o.CustomerId
    WHERE c.Email = 'dp800-tsqlt@example.test';

    DELETE o FROM sales.[Order] AS o JOIN sales.Customer AS c ON c.CustomerId = o.CustomerId
    WHERE c.Email = 'dp800-tsqlt@example.test';

    DELETE sales.Customer WHERE Email = 'dp800-tsqlt@example.test';
    DELETE sales.Product WHERE Sku = 'DP800-TSQLT';
END;
GO
CREATE PROCEDURE PlaceOrderTests.SetUp AS
BEGIN
    EXEC PlaceOrderTests.CleanUp;
    INSERT sales.Customer (CustomerName, Email) VALUES (N'Test customer', 'dp800-tsqlt@example.test');
    INSERT sales.Product (Sku, Name, ListPrice) VALUES ('DP800-TSQLT', N'Test product', 7.50);
END;
GO
CREATE PROCEDURE PlaceOrderTests.[test happy path creates one line]
--[@tSQLt:NoTransaction]('PlaceOrderTests.CleanUp')
AS
BEGIN
    DECLARE @Customer int = (SELECT CustomerId FROM sales.Customer WHERE Email = 'dp800-tsqlt@example.test'),
            @Product int = (SELECT ProductId FROM sales.Product WHERE Sku = 'DP800-TSQLT'),
            @OrderId int, @Count int;
    EXEC sales.usp_PlaceOrder @Customer, @Product, 2, @OrderId OUTPUT;
    SELECT @Count = COUNT(*) FROM sales.OrderLine
    WHERE OrderId = @OrderId AND ProductId = @Product AND Quantity = 2 AND UnitPrice = 7.50;
    EXEC tSQLt.AssertEquals @Expected = 1, @Actual = @Count;
END;
GO
CREATE PROCEDURE PlaceOrderTests.[test zero quantity throws business error]
--[@tSQLt:NoTransaction]('PlaceOrderTests.CleanUp')
AS
BEGIN
    DECLARE @Customer int = (SELECT CustomerId FROM sales.Customer WHERE Email = 'dp800-tsqlt@example.test'),
            @Product int = (SELECT ProductId FROM sales.Product WHERE Sku = 'DP800-TSQLT'),
            @OrderId int;
    EXEC tSQLt.ExpectException @ExpectedErrorNumber = 50001, @ExpectedMessage = N'Quantity must be positive.';
    EXEC sales.usp_PlaceOrder @Customer, @Product, 0, @OrderId OUTPUT;
END;
GO
CREATE PROCEDURE PlaceOrderTests.[test missing product rolls back header and audit]
--[@tSQLt:NoTransaction]('PlaceOrderTests.CleanUp')
AS
BEGIN
    DECLARE @Customer int = (SELECT CustomerId FROM sales.Customer WHERE Email = 'dp800-tsqlt@example.test'),
            @OrderId int, @ActualError int, @Headers int, @Audits int;
    BEGIN TRY
        EXEC sales.usp_PlaceOrder @Customer, -1, 1, @OrderId OUTPUT;
    END TRY
    BEGIN CATCH
        SET @ActualError = ERROR_NUMBER();
    END CATCH;
    SELECT @Headers = COUNT(*) FROM sales.[Order] WHERE CustomerId = @Customer;
    SELECT @Audits = COUNT(*) FROM sales.OrderAudit WHERE NewCustomerId = @Customer;
    EXEC tSQLt.AssertEquals @Expected = 50001, @Actual = @ActualError;
    EXEC tSQLt.AssertEquals @Expected = NULL, @Actual = @OrderId;
    EXEC tSQLt.AssertEquals @Expected = 0, @Actual = @Headers;
    EXEC tSQLt.AssertEquals @Expected = 0, @Actual = @Audits;
END;
GO
EXEC tSQLt.Run N'PlaceOrderTests';
GO
~~~

All three tests passed on SQL Server 2025 CU11 with tSQLt 1.0.8083.3529.

## Task 2 - Create CI and deployment workflow

Save as `.github/workflows/sqlproj-ci.yml` in the lab exercise branch. Configure repository variables `TSQLT_ZIP_URL` and `TSQLT_SHA256` for the pinned distribution. The tested 1.0.8083.3529 archive from `https://tsqlt.org/download/tsqlt/` had SHA-256 `af841f357dd9189f8b197c34c5014fe0dbabd3be34b024ed46967dafe13d4f50`. The CI SQL password below is a fixture for an ephemeral local container. Store real connection settings in environment-specific configuration. The repository and deployment classes are built from the same SQL project, using platform overrides. Confirm the Azure variant of the imported project is compatible before enabling deployment.

~~~yaml
name: SQL project CI

on:
  pull_request:
  push:
    branches: [main]

permissions:
  contents: read

jobs:
  build-test:
    runs-on: ubuntu-latest
    env:
      CI_SQL_PASSWORD: 'Dp800!OnlyAnEphemeralFixture9'
    services:
      sql:
        image: mcr.microsoft.com/mssql/server:2025-latest
        env:
          ACCEPT_EULA: 'Y'
          MSSQL_PID: Developer
          MSSQL_SA_PASSWORD: 'Dp800!OnlyAnEphemeralFixture9'
        ports:
          - 1433:1433
        options: >-
          --health-cmd "/opt/mssql-tools18/bin/sqlcmd -C -S localhost -U sa -P Dp800!OnlyAnEphemeralFixture9 -Q 'SELECT 1' -b"
          --health-interval 10s --health-timeout 5s --health-retries 20
    steps:
      - uses: actions/checkout@v4
      - uses: actions/setup-dotnet@v4
        with:
          dotnet-version: '8.0.x'
      - run: dotnet tool install --global microsoft.sqlpackage
      - run: dotnet build src/Dp800Lab.sqlproj -c Release -o out/local
      - run: >-
          sqlpackage /Action:Publish /SourceFile:out/local/Dp800Lab.dacpac
          "/TargetConnectionString:Server=localhost,1433;Database=Dp800Test;User ID=sa;Password=$CI_SQL_PASSWORD;Encrypt=True;TrustServerCertificate=True"
      - name: Run database unit tests
        env:
          SQL_CONTAINER: ${{ job.services.sql.id }}
          TSQLT_ZIP_URL: ${{ vars.TSQLT_ZIP_URL }}
          TSQLT_SHA256: ${{ vars.TSQLT_SHA256 }}
        run: |
          set -euo pipefail
          curl --fail --location "$TSQLT_ZIP_URL" --output tsqlt.zip
          printf '%s  tsqlt.zip\n' "$TSQLT_SHA256" | sha256sum --check
          unzip -q tsqlt.zip -d tsqlt
          run_sql() {
            docker exec -i -e SQLCMDPASSWORD="$CI_SQL_PASSWORD" "$SQL_CONTAINER" \
              /opt/mssql-tools18/bin/sqlcmd -b -C -S localhost -U sa -d "$1" < "$2"
          }
          run_sql master "$(find tsqlt -name PrepareServer.sql -print -quit)"
          run_sql Dp800Test "$(find tsqlt -name tSQLt.class.sql -print -quit)"
          run_sql Dp800Test tests/PlaceOrderTests.sql
      - run: >-
          dotnet build src/Dp800Lab.sqlproj -c Release -o out/azure
          -p:DSP=Microsoft.Data.Tools.Schema.Sql.SqlAzureV12DatabaseSchemaProvider
      - uses: actions/upload-artifact@v4
        with:
          name: azure-dacpac
          path: out/azure/Dp800Lab.dacpac
          if-no-files-found: error

  deploy:
    if: github.event_name == 'push' && github.ref == 'refs/heads/main'
    needs: build-test
    runs-on: ubuntu-latest
    environment: prod
    permissions:
      contents: read
      id-token: write
    steps:
      - uses: actions/download-artifact@v4
        with:
          name: azure-dacpac
      - uses: actions/setup-dotnet@v4
        with:
          dotnet-version: '8.0.x'
      - run: dotnet tool install --global microsoft.sqlpackage
      - uses: azure/login@v2
        with:
          client-id: ${{ vars.AZURE_CLIENT_ID }}
          tenant-id: ${{ vars.AZURE_TENANT_ID }}
          subscription-id: ${{ vars.AZURE_SUBSCRIPTION_ID }}
      - name: Publish approved DACPAC
        env:
          SQL_SERVER: ${{ vars.AZURE_SQL_SERVER }}
          SQL_DATABASE: ${{ vars.AZURE_SQL_DATABASE }}
        run: |
          set -euo pipefail
          token="$(az account get-access-token --resource https://database.windows.net/ --query accessToken -o tsv)"
          echo "::add-mask::$token"
          sqlpackage /Action:Publish /SourceFile:Dp800Lab.dacpac \
            "/TargetConnectionString:Server=tcp:$SQL_SERVER,1433;Database=$SQL_DATABASE;Encrypt=True;TrustServerCertificate=False" \
            "/AccessToken:$token" /p:BlockOnPossibleDataLoss=True
~~~

A unit test checks one procedure and its business or transaction behavior with controlled fixtures. Integration tests exercise the built DACPAC against a clean engine and can cover driver connectivity, migration of existing data and permissions. Run the build, unit tests and disposable publish on PRs. Run those checks again on `main` and add a passwordless staging/deployment smoke test using the actual Entra identity before promoting to production.

## Task 3 - Configure approvals and resolve a conflict

- Create GitHub environment `prod`, add a required reviewer where the repository plan supports it, and limit deployment to `main`. Set the deploy variables there. Set up the Entra federated credential for subject `repo:<owner>/<repository>:environment:prod` and audience `api://AzureADTokenExchange`. Create a database user for the deployment principal and grant the schema change permissions the DACPAC needs. Provide a runner network path to that SQL server, for example a runner inside the permitted network.
- Add `/06-cicd-sqlproj/ @<your-github-user>` to `.github/CODEOWNERS`. Create a ruleset for `main` requiring a PR and the `build-test` check. Require code-owner review if the GitHub plan permits it.
- In the practice branch, create two branches from the same base. Edit the same SQL line differently, commit both, and merge one into the other. Resolve the conflict in the SQL file, remove the markers, rebuild, stage the file and commit the merge. Open a PR and verify `build-test` before merging. The push workflow should reach the `prod` approval gate. [GitHub environment protection](https://docs.github.com/actions/managing-workflow-runs-and-deployments/managing-deployments/managing-environments-for-deployment) · [Azure OIDC login](https://learn.microsoft.com/azure/developer/github/connect-from-azure-openid-connect)
