param(
  [string]$Service = ""
)

$ErrorActionPreference = "Stop"

Set-Location -LiteralPath (Join-Path $PSScriptRoot "..")

if ([string]::IsNullOrWhiteSpace($Service)) {
  docker compose logs -f
} else {
  docker compose logs -f $Service
}
