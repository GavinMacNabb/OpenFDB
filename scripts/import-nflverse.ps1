param(
  [string]$Datasets = "pbp,schedules,players,rosters",
  [string]$Seasons = "",
  [switch]$All,
  [switch]$Force
)

$ErrorActionPreference = "Stop"

Set-Location -LiteralPath (Join-Path $PSScriptRoot "..")

docker compose up -d postgres elasticsearch
& (Join-Path $PSScriptRoot "db-migrate.ps1")

$argsList = @(
  "compose", "run", "--build", "--rm", "downloader",
  "python", "-m", "openfdb_downloader", "run",
  "--datasets", $Datasets,
  "--nflverse-only"
)

if (-not $All -and -not [string]::IsNullOrWhiteSpace($Seasons)) {
  $argsList += @("--seasons", $Seasons)
}

if ($All) {
  $argsList += @("--seasons", "all")
}

if ($Force) {
  $argsList += "--force"
}

& docker @argsList
