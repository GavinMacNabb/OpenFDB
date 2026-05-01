$ErrorActionPreference = "Stop"

Set-Location -LiteralPath (Join-Path $PSScriptRoot "..")

$migrationFiles = Get-ChildItem -LiteralPath "db/init" -Filter "*.sql" | Sort-Object Name

foreach ($file in $migrationFiles) {
  Write-Host "Applying $($file.Name)..."
  Get-Content -LiteralPath $file.FullName -Raw -Encoding UTF8 |
    docker compose exec -T postgres sh -lc 'psql -U "$POSTGRES_USER" -d "$POSTGRES_DB" -v ON_ERROR_STOP=1'
}

Write-Host "Database migrations applied."
