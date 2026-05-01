param(
  [string]$Datasets = "",
  [string]$Seasons = "",
  [string]$RssFeeds = "",
  [switch]$NflverseOnly,
  [switch]$RssOnly,
  [switch]$Force
)

$ErrorActionPreference = "Stop"

Set-Location -LiteralPath (Join-Path $PSScriptRoot "..")

docker compose up -d postgres elasticsearch
& (Join-Path $PSScriptRoot "db-migrate.ps1")

$argsList = @("compose", "run", "--build", "--rm", "downloader", "python", "-m", "openfdb_downloader", "run")

if (-not [string]::IsNullOrWhiteSpace($Datasets)) {
  $argsList += @("--datasets", $Datasets)
}

if (-not [string]::IsNullOrWhiteSpace($Seasons)) {
  $argsList += @("--seasons", $Seasons)
}

if (-not [string]::IsNullOrWhiteSpace($RssFeeds)) {
  $argsList += @("--rss-feeds", $RssFeeds)
}

if ($NflverseOnly) {
  $argsList += "--nflverse-only"
}

if ($RssOnly) {
  $argsList += "--rss-only"
}

if ($Force) {
  $argsList += "--force"
}

& docker @argsList
