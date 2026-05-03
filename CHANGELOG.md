# Changelog

All notable changes to OpenFDB should be documented in this file.

The project uses semantic versioning. Update this file in the same change as any code, schema, infrastructure, script, or documentation update.

## [0.1.6] - 2026-05-03

### Added

- Added player-season analyst views for QB, rushing, receiving, and production-ranked QB/RB/WR/TE leaderboards.
- Added team media summary views for record context, offensive identity, EPA, scoring, turnovers, and pass/rush mix.
- Added the `OpenFDB Player Broadcast Overview` dashboard for selected player summaries, season history, position leaders, team context, and team playmakers.
- Added cross-dashboard links between NFL organizations, team season overview, player broadcast overview, roster rows, leaderboards, and playmaker tables.
- Added partial play-by-play indexes for passer, rusher, and receiver player dashboard lookups.
- Kept SQL migration re-runs idempotent when analyst player views depend on rebuilt explorer views.

### Changed

- Extended typed play-by-play analyst fields with player IDs, names, yardage, touchdowns, EPA/WPA, air yards, YAC, interceptions, and sacks.
- Documented player broadcast dashboard support and bumped the documented project version to `0.1.6`.

## [0.1.5] - 2026-05-02

### Changed

- Changed NFL dashboard season selectors to prioritize 2025 until 2026 Week 1 play-by-play rows are imported, then automatically prefer 2026.
- Documented the temporary 2025 season default behavior.
- Bumped the documented project version to `0.1.5`.

## [0.1.4] - 2026-05-01

### Added

- Added an NFL analyst starting-ideas document for broadcast-oriented team identity, situational tendency, explosive play, drive, matchup, and note-generation workflows.
- Added analyst SQL views for typed play-by-play rows, situational team splits, weekly trends, explosive play drilldowns, drive summaries, and broadcast-note candidates.
- Added partial play-by-play indexes for season/team and season/week/team analyst queries.

### Changed

- Documented the analyst workflow and starter database views in the README.
- Bumped the documented project version to `0.1.4`.

## [0.1.3] - 2026-05-01

### Added

- Added a current 32-team NFL organization dimension with full display names, conference, division, and 4x8 grid ordering.
- Added the `OpenFDB NFL Organizations` dashboard with a 4x8 team grid linking into team season pages.
- Added the `OpenFDB Team Season Overview` dashboard for season-specific team summaries, games, rosters, roster breakdowns, and play-by-play stats.

### Changed

- Replaced the broad football explorer dashboard with dedicated organization directory and team overview dashboards.
- Updated explorer views to expose full team names alongside nflverse team codes.
- Bumped the documented project version to `0.1.3`.

## [0.1.2] - 2026-05-01

### Added

- Added explorer SQL views for seasons, organizations, games, rosters, team summaries, and play-by-play season stats.
- Added the `OpenFDB Football Explorer` Grafana dashboard with season, organization, and game-type filters.
- Added dashboard panels for organization standings, selected organization summaries, games, rosters, and season stats.

### Changed

- Bumped the documented project version to `0.1.2`.

## [0.1.1] - 2026-05-01

### Added

- Added daily downloader endpoint checks for configured nflverse GitHub release endpoints and RSS feeds, with status written to `data_connections` and operational events.
- Documented Windows background-running options using Docker Desktop, Compose restart policy, and Task Scheduler.

### Changed

- Changed the long-running downloader schedule default from weekly to daily.
- Added `DOWNLOADER_ENDPOINT_TIMEOUT_SECONDS` for source endpoint checks.
- Bumped the documented project version to `0.1.1`.

## [0.1.0] - 2026-05-01

### Added

- Established OpenFDB as a Docker-first stack with Grafana, Nginx, Postgres, Elasticsearch, and a Python downloader service.
- Added nflverse GitHub release ingestion for play-by-play, schedules, players, and rosters.
- Added RSS feed ingestion scaffolding.
- Added weekly downloader scheduling, manual downloader scripts, idempotent database migrations, and event logging to Postgres and Elasticsearch.
- Added Grafana provisioning for Postgres and Elasticsearch datasources.
- Added an ingestion overview dashboard with stat panels, daily and weekly timeseries, weekly percentage change, heatmap, dataset inventory, recent imports, and table breakdown panels.
- Added dashboard support views for ingest totals, daily ingest, weekly ingest, weekly growth, and database table breakdown.
- Added `VERSION` file starting at `0.1.0`.
- Added a project rule requiring changelog updates with every repository change.

### Changed

- Removed the initialized static application scaffold so Grafana is the only frontend.
- Reworked the repository documentation around stack startup, downloader usage, operations, and data sources.
