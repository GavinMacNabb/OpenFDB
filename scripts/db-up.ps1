$ErrorActionPreference = "Stop"

Set-Location -LiteralPath (Join-Path $PSScriptRoot "..")

docker compose up -d postgres elasticsearch
docker compose ps postgres elasticsearch
