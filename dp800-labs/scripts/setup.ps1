# Windows version of setup.sh. Run from the repo root: ./scripts/setup.ps1
param([string]$ServerInstance)

$ErrorActionPreference = 'Stop'
Set-Location (Join-Path $PSScriptRoot '..')
New-Item -ItemType Directory -Force backups | Out-Null
$bak = 'backups/AdventureWorks2022.bak'
if (-not (Test-Path $bak)) {
  Write-Host '>> Downloading AdventureWorks2022.bak'
  Invoke-WebRequest -Uri 'https://github.com/Microsoft/sql-server-samples/releases/download/adventureworks/AdventureWorks2022.bak' -OutFile $bak
}

if ($ServerInstance) {
  Write-Host ">> Connecting to SQL Server 2025 at $ServerInstance (Windows authentication)"
  sqlcmd -S $ServerInstance -E -C -b -l 5 -Q "IF CONVERT(int, SERVERPROPERTY('ProductMajorVersion')) <> 17 THROW 50000, 'SQL Server 2025 is required.', 1;"
  if ($LASTEXITCODE -ne 0) { throw 'Could not connect to SQL Server 2025.' }
  $backupPath = (Resolve-Path $bak).Path.Replace("'", "''")
  $backupArgument = 'BackupPath="' + $backupPath + '"'
  sqlcmd -S $ServerInstance -E -C -b -v $backupArgument -i scripts/sql/init.sql
  if ($LASTEXITCODE -ne 0) { throw 'Database initialization failed.' }
  Write-Host ">> Done. Connect to $ServerInstance using Windows authentication. Databases: AdventureWorks2022, Dp800Lab"
  return
}

if (-not (Test-Path .env)) { Copy-Item .env.example .env }
$pw = (Get-Content .env | Where-Object { $_ -match '^MSSQL_SA_PASSWORD=' }) -replace '^MSSQL_SA_PASSWORD=', ''
Write-Host '>> Starting SQL Server 2025'
docker compose up -d
if ($LASTEXITCODE -ne 0) { throw 'Docker Compose failed to start SQL Server.' }
Write-Host '>> Waiting for SQL Server to be healthy'
$deadline = (Get-Date).AddMinutes(5)
while ((docker inspect -f '{{.State.Health.Status}}' dp800-sql) -ne 'healthy') {
  if ($LASTEXITCODE -ne 0 -or (Get-Date) -ge $deadline) {
    throw 'SQL Server did not become healthy. Inspect docker compose logs sql.'
  }
  Start-Sleep 3
}
Write-Host '>> Restoring AdventureWorks2022 and creating Dp800Lab'
docker exec dp800-sql /opt/mssql-tools18/bin/sqlcmd -C -S localhost -U sa -P $pw -b -v BackupPath=/backups/AdventureWorks2022.bak -i /scripts/init.sql
if ($LASTEXITCODE -ne 0) { throw 'Database initialization failed.' }
Write-Host '>> Done. Connect to localhost,1433 as sa. Databases: AdventureWorks2022, Dp800Lab'
