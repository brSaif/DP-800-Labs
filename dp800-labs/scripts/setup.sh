#!/usr/bin/env bash
# One command for Day 1: starts SQL Server 2025, restores AdventureWorks2022, creates Dp800Lab.
set -euo pipefail
cd "$(dirname "$0")/.."

[ -f .env ] || cp .env.example .env
set -a; source .env; set +a

mkdir -p backups
BAK=backups/AdventureWorks2022.bak
if [ ! -f "$BAK" ]; then
  echo ">> Downloading AdventureWorks2022.bak"
  curl -fL -o "$BAK" https://github.com/Microsoft/sql-server-samples/releases/download/adventureworks/AdventureWorks2022.bak
fi

echo ">> Starting SQL Server 2025"
docker compose up -d
echo ">> Waiting for SQL Server to be healthy"
deadline=$((SECONDS + 300))
until [ "$(docker inspect -f '{{.State.Health.Status}}' dp800-sql)" = "healthy" ]; do
  if [ "$SECONDS" -ge "$deadline" ]; then
    echo 'SQL Server did not become healthy. Inspect docker compose logs sql.' >&2
    exit 1
  fi
  sleep 3
done

echo ">> Restoring AdventureWorks2022 and creating Dp800Lab"
docker exec dp800-sql /opt/mssql-tools18/bin/sqlcmd -C -S localhost -U sa -P "$MSSQL_SA_PASSWORD" -b -v BackupPath=/backups/AdventureWorks2022.bak -i /scripts/init.sql

echo ">> Done. Connect to localhost,1433 as sa (password in .env). Databases: AdventureWorks2022, Dp800Lab"
