# OpenFDB

OpenFDB is a Docker-first football data workspace. The repository is intentionally limited to:

- Grafana as the frontend.
- Nginx as the traffic entrypoint.
- Postgres as the structured data backend.
- Elasticsearch as the event/log backend.
- A Python downloader service for nflverse release data and RSS feeds.

The nflverse package repository is `nflverse/nflverse`, but the automated CSV data releases are published from `nflverse/nflverse-data`. OpenFDB defaults to `nflverse/nflverse-data` so it can pull play-by-play, schedules, players, and rosters directly from GitHub releases.

Current version: `0.1.6`

## Requirements

- Docker Desktop with Compose v2.
- Enough local disk for the Postgres, Grafana, Elasticsearch, and downloader volumes.
- Optional: a GitHub token in `GITHUB_TOKEN` if you expect heavy release API usage.

## Quick Start

Copy the example environment file if you want to customize ports, credentials, datasets, seasons, or RSS feeds:

```powershell
Copy-Item .env.example .env
```

Start the full stack:

```powershell
scripts\stack-up.cmd
```

Startup applies the SQL files in `db/init` before Grafana and the downloader start. This matters when you already have a Postgres volume from an older schema.

Open Grafana through Nginx:

```text
http://localhost:8080
```

Default login:

```text
admin / openfdb_admin
```

Grafana is provisioned with:

- `OpenFDB Postgres`
- `OpenFDB Elasticsearch`
- `OpenFDB / OpenFDB Overview` dashboard
- `OpenFDB / OpenFDB NFL Organizations` dashboard
- `OpenFDB / OpenFDB Team Season Overview` dashboard
- `OpenFDB / OpenFDB Player Broadcast Overview` dashboard

The NFL dashboard season dropdowns prioritize 2025 as the default until 2026 Week 1 play-by-play rows are imported. Once those rows exist, 2026 moves to the top of the season selector automatically.

## Run The Downloader

Run a one-time nflverse sync for the configured datasets and seasons:

```powershell
scripts\run-downloader.cmd -NflverseOnly
```

The wrapper starts Postgres and Elasticsearch if needed, reapplies idempotent SQL migrations, rebuilds the downloader image, and then runs the importer.

Run only the 2024 and 2025 play-by-play files:

```powershell
scripts\run-downloader.cmd -NflverseOnly -Datasets pbp -Seasons 2024,2025
```

Backfill every matching season available in the configured release assets:

```powershell
scripts\import-nflverse.cmd -All
```

Force a re-import even when GitHub release asset metadata has not changed:

```powershell
scripts\run-downloader.cmd -NflverseOnly -Force
```

Run RSS ingestion only:

```powershell
scripts\run-downloader.cmd -RssOnly -RssFeeds "https://example.com/feed.xml,https://example.com/other.xml"
```

## Daily Schedule

The `downloader` container is long-running and sleeps between scheduled runs. By default:

```text
DOWNLOADER_INTERVAL_HOURS=24
DOWNLOADER_RUN_ON_START=false
DOWNLOADER_ENDPOINT_TIMEOUT_SECONDS=30
```

Set `DOWNLOADER_RUN_ON_START=true` in `.env` if you want the container to run immediately when the stack starts, then continue daily.

The daily job checks configured source endpoints before importing. GitHub release endpoint checks are recorded for nflverse datasets, and RSS endpoint checks are recorded for configured feeds. Unchanged nflverse assets are skipped; changed assets are downloaded, parsed, and upserted into Postgres.

## Background Options

For this Windows computer, the simplest background setup is to let Docker Compose manage the long-running `downloader` service:

```powershell
scripts\stack-up.cmd
```

The Compose services use `restart: unless-stopped`, so Docker Desktop will bring them back after container failures and normal Docker restarts. For hands-off startup after reboot, enable Docker Desktop to start when you log in, then either keep the stack running or create a Windows Task Scheduler task that runs this command at logon:

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File C:\Users\GHUB\Desktop\repos\Lab\OpenFDB\scripts\stack-up.ps1
```

If you prefer not to keep the full stack running all day, schedule a daily task for `scripts\run-downloader.cmd` instead. That starts the required database services, applies migrations, runs one import, and exits.

## Data Model

Postgres initialization lives in `db/init/001_schema.sql`.

Primary tables:

- `download_runs` records every downloader attempt, status, source URL, release tag, asset name, row counts, file hash, and error message.
- `nflverse_records` stores one JSONB payload per nflverse row with a stable source key and row hash. Repeated imports upsert by dataset, season, and source key.
- `rss_feed_items` stores RSS entries by feed URL and item ID.
- `event_logs` stores operational logs from the downloader.
- `data_connections` tracks high-level connection status for nflverse, RSS, and Elasticsearch.

Elasticsearch receives the same downloader events in the `openfdb-events` index by default.

Explorer support views live in `db/init/004_explorer_views.sql`. They expose seasons, current NFL organizations, games, rosters, team summaries, and play-by-play season stats for Grafana.

Analyst support views live in `db/init/005_analyst_views.sql`. They expose typed play-by-play rows, situational team splits, weekly trends, explosive plays, drive summaries, broadcast-note candidates, player season summaries, position leaderboards, and team media summaries.

## Analyst Workflow

OpenFDB is starting to grow a broadcast/team analyst layer on top of the raw nflverse rows. The initial ideas are tracked in `docs/analyst-starting-ideas.md` and focus on:

- Team identity and weekly form.
- Down, distance, field-zone, score-state, and clock-state tendencies.
- Explosive play and drive-level drilldowns.
- Player production leaders, selected-player season summaries, and team playmaker context.
- Broadcast-ready note candidates that can become Grafana panels.

## Config

Common `.env` values:

```text
NGINX_PORT=8080
POSTGRES_PORT=5432
ELASTICSEARCH_PORT=9200

NFLVERSE_REPO=nflverse/nflverse-data
NFLVERSE_DATASETS=pbp,schedules,players,rosters
NFLVERSE_SEASONS=1999-2026

RSS_FEED_URLS=
DOWNLOADER_RUN_ON_START=false
DOWNLOADER_INTERVAL_HOURS=24
DOWNLOADER_ENDPOINT_TIMEOUT_SECONDS=30
DOWNLOADER_FORCE=false
```

Dataset mapping:

- `pbp` reads release tag `pbp` and assets like `play_by_play_2025.csv`.
- `schedules` reads release tag `schedules` and asset `games.csv`.
- `players` reads release tag `players` and asset `players.csv`.
- `rosters` reads release tag `rosters` and assets like `roster_2025.csv`.

## Operations

Start everything:

```powershell
scripts\stack-up.cmd
```

Tail logs:

```powershell
scripts\logs.cmd
scripts\logs.cmd downloader
```

Open Postgres:

```powershell
scripts\db-shell.cmd
```

Apply SQL initialization files to an existing database:

```powershell
scripts\db-migrate.cmd
```

Stop the stack without deleting volumes:

```powershell
scripts\stack-down.cmd
```

Reset persisted data when you deliberately want a fresh local database:

```powershell
docker compose down -v
scripts\stack-up.cmd
```

## Change Management

OpenFDB tracks the current project version in `VERSION` and records notable changes in `CHANGELOG.md`.

Every repository change should update `CHANGELOG.md` in the same change set. See `CONTRIBUTING.md` for the versioning and changelog rule.

## Project Structure

```text
.
|-- AGENTS.md
|-- CHANGELOG.md
|-- CONTRIBUTING.md
|-- docs/
|-- VERSION
|-- db/init/
|-- docker-compose.yml
|-- grafana/
|   |-- dashboards/openfdb-overview.json
|   |-- dashboards/openfdb-nfl-organizations.json
|   |-- dashboards/openfdb-team-season-overview.json
|   |-- dashboards/openfdb-player-broadcast-overview.json
|   `-- provisioning/
|-- nginx/conf.d/openfdb.conf
|-- scripts/
|-- services/downloader/
|   |-- Dockerfile
|   |-- requirements.txt
|   `-- openfdb_downloader/
`-- README.md
```

## Source Links

- nflverse package hub: https://github.com/nflverse/nflverse
- nflverse data releases: https://github.com/nflverse/nflverse-data/releases
- nflreadr data docs: https://nflreadr.nflverse.com/
