$ErrorActionPreference = "Stop"

Set-Location -LiteralPath (Join-Path $PSScriptRoot "..")

docker compose up -d --build postgres elasticsearch
docker compose run --rm migrate
docker compose up -d --build
docker compose ps
