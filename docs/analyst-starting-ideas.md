# NFL Analyst Starting Ideas

OpenFDB should help an analyst move from raw play-by-play rows to broadcast-ready football questions. The first target is a team-season workflow that answers what a team is, where it wins, where it leaks value, and what viewers should watch for in a matchup.

## Analyst Questions

- What is this team's offensive identity: pass-first, run-first, balanced, explosive, efficient, or turnover-driven?
- Which situations define the team: early downs, third down, fourth down, red zone, two-minute, late-game, leading, trailing, or tied?
- What is changing week to week instead of hiding inside season totals?
- Which plays created the biggest swings in EPA, WPA, field position, or score?
- Which drives ended because of sacks, turnovers, penalties, failed third downs, or red-zone stalls?
- What matchup note can be explained clearly in one sentence during a broadcast?

## Starting Dashboard Concepts

- Team Analyst Overview: identity, record context, EPA, success rate, pass/run mix, turnovers, explosives, and weekly trend lines.
- Situational Tendencies: down, distance, field zone, score state, and clock-state splits.
- Explosive Play Explorer: 20-plus yard passes, 10-plus yard runs, touchdown explosives, and biggest EPA/WPA plays.
- Drive Analyzer: plays per drive, yards per drive, total EPA, three-and-outs, turnovers, sacks, and touchdowns.
- Broadcast Notes: precomputed note candidates such as pass rate, explosive play volume, and late-game EPA.
- Matchup Card: selected team versus opponent with offensive and defensive situational comparisons.
- Player Broadcast Overview: QB/RB/WR/TE season leaders, selected player history, team context, and clickable paths back to team and organization dashboards.
- Organization History Overview and Player Career Overview: all-seasons summaries for team history, player careers, career leaders, and best single seasons.

## Starter Database Views

The initial analyst layer lives in `db/init/005_analyst_views.sql`.

These views are intended for filtered dashboard queries, especially season/team and season/week/team slices. Avoid unfiltered full-history panels unless the view is later materialized or further indexed.

- `dashboard_analyst_pbp_typed` turns common play-by-play JSON fields into typed columns.
- `dashboard_analyst_team_situational_splits` aggregates team performance by down, distance, field zone, score state, and clock state.
- `dashboard_analyst_team_weekly_trends` exposes week-by-week team identity and performance metrics.
- `dashboard_analyst_explosive_plays` lists explosive rushes and passes for drilldowns.
- `dashboard_analyst_drive_summaries` summarizes team drives with EPA, yards, turnovers, sacks, touchdowns, and three-and-outs.
- `dashboard_analyst_broadcast_notes` provides first-pass note candidates for analyst panels.
- `dashboard_analyst_player_season_stats` summarizes QB, rushing, and receiving production by player, season, team, and game type.
- `dashboard_analyst_position_season_leaders` ranks QB/RB/WR/TE seasons by production while exposing efficiency context.
- `dashboard_analyst_team_season_media_summary` combines record context with offensive identity, EPA, scoring, turnovers, and pass/rush mix.
- `dashboard_analyst_team_all_seasons_summary` aggregates organization performance across every imported season.
- `dashboard_analyst_player_career_stats` aggregates player production across every imported season.
- `dashboard_analyst_position_career_leaders` ranks QB/RB/WR/TE careers by production.

## Next Build Steps

- Add a Grafana `OpenFDB Team Analyst Overview` dashboard using the starter views.
- Add defensive companion views by grouping on `defteam` so matchup cards can compare offense versus opponent defense.
- Expand player-level leaderboards beyond offensive production into tacklers, turnover creators, and special teams as fields are confirmed in imported payloads.
- Add field-position and drive-result panels once drive-end fields are normalized.
- Add curated note-ranking rules so the broadcast notes table surfaces unusual or high-signal trends first.
