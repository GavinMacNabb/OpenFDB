DROP VIEW IF EXISTS dashboard_analyst_broadcast_notes;
DO $$
BEGIN
  IF EXISTS (SELECT 1 FROM pg_matviews WHERE schemaname = 'public' AND matviewname = 'dashboard_analyst_position_career_leaders') THEN
    EXECUTE 'DROP MATERIALIZED VIEW dashboard_analyst_position_career_leaders';
  ELSIF EXISTS (SELECT 1 FROM pg_views WHERE schemaname = 'public' AND viewname = 'dashboard_analyst_position_career_leaders') THEN
    EXECUTE 'DROP VIEW dashboard_analyst_position_career_leaders';
  END IF;

  IF EXISTS (SELECT 1 FROM pg_matviews WHERE schemaname = 'public' AND matviewname = 'dashboard_analyst_player_career_stats') THEN
    EXECUTE 'DROP MATERIALIZED VIEW dashboard_analyst_player_career_stats';
  ELSIF EXISTS (SELECT 1 FROM pg_views WHERE schemaname = 'public' AND viewname = 'dashboard_analyst_player_career_stats') THEN
    EXECUTE 'DROP VIEW dashboard_analyst_player_career_stats';
  END IF;

  IF EXISTS (SELECT 1 FROM pg_matviews WHERE schemaname = 'public' AND matviewname = 'dashboard_analyst_team_all_seasons_summary') THEN
    EXECUTE 'DROP MATERIALIZED VIEW dashboard_analyst_team_all_seasons_summary';
  ELSIF EXISTS (SELECT 1 FROM pg_views WHERE schemaname = 'public' AND viewname = 'dashboard_analyst_team_all_seasons_summary') THEN
    EXECUTE 'DROP VIEW dashboard_analyst_team_all_seasons_summary';
  END IF;

END $$;
DROP VIEW IF EXISTS dashboard_analyst_team_season_media_summary;
DROP VIEW IF EXISTS dashboard_analyst_position_season_leaders;
DO $$
BEGIN
  IF EXISTS (SELECT 1 FROM pg_matviews WHERE schemaname = 'public' AND matviewname = 'dashboard_analyst_player_season_stats') THEN
    EXECUTE 'DROP MATERIALIZED VIEW dashboard_analyst_player_season_stats';
  ELSIF EXISTS (SELECT 1 FROM pg_views WHERE schemaname = 'public' AND viewname = 'dashboard_analyst_player_season_stats') THEN
    EXECUTE 'DROP VIEW dashboard_analyst_player_season_stats';
  END IF;
END $$;
DROP VIEW IF EXISTS dashboard_analyst_drive_summaries;
DROP VIEW IF EXISTS dashboard_analyst_explosive_plays;
DROP VIEW IF EXISTS dashboard_analyst_team_weekly_trends;
DROP VIEW IF EXISTS dashboard_analyst_team_situational_splits;
DROP VIEW IF EXISTS dashboard_analyst_pbp_typed;

CREATE OR REPLACE VIEW dashboard_analyst_pbp_typed AS
SELECT
  season,
  CASE
    WHEN payload->>'week' ~ '^\d+$' THEN (payload->>'week')::integer
    ELSE NULL
  END AS week,
  COALESCE(NULLIF(payload->>'game_type', ''), NULLIF(payload->>'season_type', ''), 'REG') AS game_type,
  NULLIF(payload->>'game_id', '') AS game_id,
  NULLIF(payload->>'play_id', '') AS play_id,
  NULLIF(payload->>'posteam', '') AS team,
  NULLIF(payload->>'defteam', '') AS opponent,
  NULLIF(payload->>'home_team', '') AS home_team,
  NULLIF(payload->>'away_team', '') AS away_team,
  NULLIF(payload->>'play_type', '') AS play_type,
  NULLIF(payload->>'desc', '') AS description,
  CASE
    WHEN payload->>'qtr' ~ '^\d+$' THEN (payload->>'qtr')::integer
    ELSE NULL
  END AS quarter,
  CASE
    WHEN payload->>'down' ~ '^\d+$' THEN (payload->>'down')::integer
    ELSE NULL
  END AS down,
  CASE
    WHEN payload->>'ydstogo' ~ '^-?\d+(\.\d+)?$' THEN (payload->>'ydstogo')::numeric
    ELSE NULL
  END AS yards_to_go,
  CASE
    WHEN payload->>'yardline_100' ~ '^-?\d+(\.\d+)?$' THEN (payload->>'yardline_100')::numeric
    ELSE NULL
  END AS yardline_100,
  CASE
    WHEN payload->>'game_seconds_remaining' ~ '^-?\d+(\.\d+)?$' THEN (payload->>'game_seconds_remaining')::numeric
    ELSE NULL
  END AS game_seconds_remaining,
  CASE
    WHEN payload->>'half_seconds_remaining' ~ '^-?\d+(\.\d+)?$' THEN (payload->>'half_seconds_remaining')::numeric
    ELSE NULL
  END AS half_seconds_remaining,
  CASE
    WHEN payload->>'posteam_score' ~ '^-?\d+(\.\d+)?$' THEN (payload->>'posteam_score')::numeric
    ELSE NULL
  END AS team_score,
  CASE
    WHEN payload->>'defteam_score' ~ '^-?\d+(\.\d+)?$' THEN (payload->>'defteam_score')::numeric
    ELSE NULL
  END AS opponent_score,
  CASE
    WHEN payload->>'score_differential' ~ '^-?\d+(\.\d+)?$' THEN (payload->>'score_differential')::numeric
    ELSE NULL
  END AS score_differential,
  COALESCE(NULLIF(payload->>'fixed_drive', ''), NULLIF(payload->>'drive', '')) AS drive_id,
  CASE
    WHEN payload->>'yards_gained' ~ '^-?\d+(\.\d+)?$' THEN (payload->>'yards_gained')::numeric
    ELSE 0
  END AS yards_gained,
  CASE
    WHEN payload->>'epa' ~ '^-?\d+(\.\d+)?$' THEN (payload->>'epa')::numeric
    ELSE NULL
  END AS epa,
  CASE
    WHEN payload->>'wpa' ~ '^-?\d+(\.\d+)?$' THEN (payload->>'wpa')::numeric
    ELSE NULL
  END AS wpa,
  CASE
    WHEN payload->>'success' ~ '^-?\d+(\.\d+)?$' THEN (payload->>'success')::numeric
    ELSE NULL
  END AS success,
  CASE
    WHEN payload->>'rush_attempt' ~ '^-?\d+(\.\d+)?$' THEN (payload->>'rush_attempt')::numeric
    WHEN payload->>'play_type' = 'run' THEN 1
    ELSE 0
  END AS rush_attempt,
  CASE
    WHEN payload->>'pass_attempt' ~ '^-?\d+(\.\d+)?$' THEN (payload->>'pass_attempt')::numeric
    WHEN payload->>'play_type' = 'pass' THEN 1
    ELSE 0
  END AS pass_attempt,
  CASE
    WHEN payload->>'first_down' ~ '^-?\d+(\.\d+)?$' THEN (payload->>'first_down')::numeric
    ELSE 0
  END AS first_down,
  CASE
    WHEN payload->>'third_down_converted' ~ '^-?\d+(\.\d+)?$' THEN (payload->>'third_down_converted')::numeric
    ELSE 0
  END AS third_down_converted,
  CASE
    WHEN payload->>'fourth_down_converted' ~ '^-?\d+(\.\d+)?$' THEN (payload->>'fourth_down_converted')::numeric
    ELSE 0
  END AS fourth_down_converted,
  CASE
    WHEN payload->>'touchdown' ~ '^-?\d+(\.\d+)?$' THEN (payload->>'touchdown')::numeric
    ELSE 0
  END AS touchdown,
  CASE
    WHEN payload->>'interception' ~ '^-?\d+(\.\d+)?$' THEN (payload->>'interception')::numeric
    ELSE 0
  END AS interception,
  CASE
    WHEN payload->>'fumble_lost' ~ '^-?\d+(\.\d+)?$' THEN (payload->>'fumble_lost')::numeric
    ELSE 0
  END AS fumble_lost,
  CASE
    WHEN payload->>'sack' ~ '^-?\d+(\.\d+)?$' THEN (payload->>'sack')::numeric
    ELSE 0
  END AS sack,
  NULLIF(payload->>'passer_player_id', '') AS passer_player_id,
  NULLIF(payload->>'passer_player_name', '') AS passer_player_name,
  NULLIF(payload->>'rusher_player_id', '') AS rusher_player_id,
  NULLIF(payload->>'rusher_player_name', '') AS rusher_player_name,
  NULLIF(payload->>'receiver_player_id', '') AS receiver_player_id,
  NULLIF(payload->>'receiver_player_name', '') AS receiver_player_name,
  NULLIF(payload->>'td_player_id', '') AS touchdown_player_id,
  CASE
    WHEN payload->>'passing_yards' ~ '^-?\d+(\.\d+)?$' THEN (payload->>'passing_yards')::numeric
    ELSE 0
  END AS passing_yards,
  CASE
    WHEN payload->>'rushing_yards' ~ '^-?\d+(\.\d+)?$' THEN (payload->>'rushing_yards')::numeric
    ELSE 0
  END AS rushing_yards,
  CASE
    WHEN payload->>'receiving_yards' ~ '^-?\d+(\.\d+)?$' THEN (payload->>'receiving_yards')::numeric
    ELSE 0
  END AS receiving_yards,
  CASE
    WHEN payload->>'pass_touchdown' ~ '^-?\d+(\.\d+)?$' THEN (payload->>'pass_touchdown')::numeric
    ELSE 0
  END AS pass_touchdown,
  CASE
    WHEN payload->>'rush_touchdown' ~ '^-?\d+(\.\d+)?$' THEN (payload->>'rush_touchdown')::numeric
    ELSE 0
  END AS rush_touchdown,
  CASE
    WHEN payload->>'complete_pass' ~ '^-?\d+(\.\d+)?$' THEN (payload->>'complete_pass')::numeric
    ELSE 0
  END AS complete_pass,
  CASE
    WHEN payload->>'air_yards' ~ '^-?\d+(\.\d+)?$' THEN (payload->>'air_yards')::numeric
    ELSE 0
  END AS air_yards,
  CASE
    WHEN payload->>'yards_after_catch' ~ '^-?\d+(\.\d+)?$' THEN (payload->>'yards_after_catch')::numeric
    ELSE 0
  END AS yards_after_catch
FROM nflverse_records
WHERE dataset = 'pbp'
  AND season <> 0;

CREATE MATERIALIZED VIEW dashboard_analyst_player_season_stats AS
WITH player_positions AS (
  SELECT DISTINCT ON (player_id, season, team)
    player_id,
    season,
    team,
    player_name,
    position
  FROM dashboard_explorer_rosters
  WHERE player_id IS NOT NULL
  ORDER BY player_id, season, team, player_name
),
player_rows AS (
  SELECT
    season,
    game_type,
    team,
    game_id,
    passer_player_id AS player_id,
    passer_player_name AS player_name,
    'QB' AS role,
    pass_attempt,
    complete_pass,
    passing_yards,
    pass_touchdown,
    interception,
    sack,
    epa,
    wpa,
    success,
    0::numeric AS rush_attempt,
    0::numeric AS rushing_yards,
    0::numeric AS rush_touchdown,
    0::numeric AS reception,
    0::numeric AS target,
    0::numeric AS receiving_yards,
    0::numeric AS receiving_touchdown,
    0::numeric AS air_yards,
    0::numeric AS yards_after_catch,
    0::integer AS explosive_runs,
    0::integer AS explosive_receptions
  FROM dashboard_analyst_pbp_typed
  WHERE passer_player_id IS NOT NULL
    AND (pass_attempt = 1 OR sack = 1)
  UNION ALL
  SELECT
    season,
    game_type,
    team,
    game_id,
    rusher_player_id,
    rusher_player_name,
    'Rusher',
    0::numeric,
    0::numeric,
    0::numeric,
    0::numeric,
    0::numeric,
    0::numeric,
    epa,
    wpa,
    success,
    rush_attempt,
    rushing_yards,
    rush_touchdown,
    0::numeric,
    0::numeric,
    0::numeric,
    0::numeric,
    0::numeric,
    0::numeric,
    CASE WHEN rush_attempt = 1 AND rushing_yards >= 10 THEN 1 ELSE 0 END,
    0::integer
  FROM dashboard_analyst_pbp_typed
  WHERE rusher_player_id IS NOT NULL
    AND rush_attempt = 1
  UNION ALL
  SELECT
    season,
    game_type,
    team,
    game_id,
    receiver_player_id,
    receiver_player_name,
    'Receiver',
    0::numeric,
    0::numeric,
    0::numeric,
    0::numeric,
    0::numeric,
    0::numeric,
    epa,
    wpa,
    success,
    0::numeric,
    0::numeric,
    0::numeric,
    complete_pass,
    pass_attempt,
    receiving_yards,
    CASE
      WHEN touchdown_player_id = receiver_player_id THEN touchdown
      ELSE 0
    END,
    air_yards,
    yards_after_catch,
    0::integer,
    CASE WHEN complete_pass = 1 AND receiving_yards >= 20 THEN 1 ELSE 0 END
  FROM dashboard_analyst_pbp_typed
  WHERE receiver_player_id IS NOT NULL
    AND pass_attempt = 1
)
SELECT
  p.season,
  p.game_type,
  p.team,
  p.player_id,
  COALESCE(max(r.player_name), max(p.player_name), p.player_id) AS player_name,
  COALESCE(max(r.position), p.role) AS position,
  p.role,
  count(DISTINCT p.game_id)::integer AS games,
  sum(p.pass_attempt)::integer AS pass_attempts,
  sum(p.complete_pass)::integer AS completions,
  sum(p.passing_yards)::integer AS passing_yards,
  sum(p.pass_touchdown)::integer AS passing_touchdowns,
  sum(p.interception)::integer AS interceptions,
  sum(p.sack)::integer AS sacks,
  sum(p.rush_attempt)::integer AS carries,
  sum(p.rushing_yards)::integer AS rushing_yards,
  sum(p.rush_touchdown)::integer AS rushing_touchdowns,
  sum(p.reception)::integer AS receptions,
  sum(p.target)::integer AS targets,
  sum(p.receiving_yards)::integer AS receiving_yards,
  sum(p.receiving_touchdown)::integer AS receiving_touchdowns,
  sum(p.air_yards)::integer AS air_yards,
  sum(p.yards_after_catch)::integer AS yards_after_catch,
  sum(p.explosive_runs)::integer AS explosive_runs,
  sum(p.explosive_receptions)::integer AS explosive_receptions,
  round(avg(p.epa), 3) AS avg_epa,
  round(sum(p.epa), 2) AS total_epa,
  round(avg(p.wpa), 3) AS avg_wpa,
  round(avg(p.success) * 100, 1) AS success_rate,
  round(sum(p.complete_pass) * 100 / NULLIF(sum(p.pass_attempt), 0), 1) AS completion_rate,
  round(sum(p.passing_yards) / NULLIF(sum(p.pass_attempt), 0), 2) AS yards_per_pass_attempt,
  round(sum(p.rushing_yards) / NULLIF(sum(p.rush_attempt), 0), 2) AS yards_per_carry,
  round(sum(p.reception) * 100 / NULLIF(sum(p.target), 0), 1) AS catch_rate,
  round(sum(p.receiving_yards) / NULLIF(sum(p.target), 0), 2) AS yards_per_target,
  round(sum(p.epa) / NULLIF(sum(p.pass_attempt) + sum(p.sack), 0), 3) AS epa_per_dropback,
  round(sum(p.epa) / NULLIF(sum(p.rush_attempt), 0), 3) AS epa_per_carry,
  round(sum(p.epa) / NULLIF(sum(p.target), 0), 3) AS epa_per_target
FROM player_rows p
LEFT JOIN player_positions r
  ON r.player_id = p.player_id
  AND r.season = p.season
  AND r.team = p.team
WHERE p.team IS NOT NULL
  AND p.player_id IS NOT NULL
GROUP BY p.season, p.game_type, p.team, p.player_id, p.role;

CREATE INDEX IF NOT EXISTS idx_dashboard_analyst_player_season_stats_player
ON dashboard_analyst_player_season_stats(player_id, game_type, role, position);

CREATE INDEX IF NOT EXISTS idx_dashboard_analyst_player_season_stats_position
ON dashboard_analyst_player_season_stats(season, game_type, role, position, team);

CREATE OR REPLACE VIEW dashboard_analyst_position_season_leaders AS
WITH grouped AS (
  SELECT
    season,
    game_type,
    team,
    player_id,
    player_name,
    position,
    role,
    games,
    pass_attempts,
    completions,
    passing_yards,
    passing_touchdowns,
    interceptions,
    sacks,
    carries,
    rushing_yards,
    rushing_touchdowns,
    receptions,
    targets,
    receiving_yards,
    receiving_touchdowns,
    air_yards,
    yards_after_catch,
    explosive_runs,
    explosive_receptions,
    total_epa,
    completion_rate,
    yards_per_pass_attempt,
    yards_per_carry,
    catch_rate,
    yards_per_target,
    epa_per_dropback,
    epa_per_carry,
    epa_per_target
  FROM dashboard_analyst_player_season_stats
  UNION ALL
  SELECT
    season,
    'All' AS game_type,
    team,
    player_id,
    max(player_name),
    max(position),
    role,
    sum(games)::integer,
    sum(pass_attempts)::integer,
    sum(completions)::integer,
    sum(passing_yards)::integer,
    sum(passing_touchdowns)::integer,
    sum(interceptions)::integer,
    sum(sacks)::integer,
    sum(carries)::integer,
    sum(rushing_yards)::integer,
    sum(rushing_touchdowns)::integer,
    sum(receptions)::integer,
    sum(targets)::integer,
    sum(receiving_yards)::integer,
    sum(receiving_touchdowns)::integer,
    sum(air_yards)::integer,
    sum(yards_after_catch)::integer,
    sum(explosive_runs)::integer,
    sum(explosive_receptions)::integer,
    round(sum(total_epa), 2),
    round(sum(completions) * 100 / NULLIF(sum(pass_attempts), 0), 1),
    round(sum(passing_yards) / NULLIF(sum(pass_attempts), 0), 2),
    round(sum(rushing_yards) / NULLIF(sum(carries), 0), 2),
    round(sum(receptions) * 100 / NULLIF(sum(targets), 0), 1),
    round(sum(receiving_yards) / NULLIF(sum(targets), 0), 2),
    round(sum(total_epa) / NULLIF(sum(pass_attempts) + sum(sacks), 0), 3),
    round(sum(total_epa) / NULLIF(sum(carries), 0), 3),
    round(sum(total_epa) / NULLIF(sum(targets), 0), 3)
  FROM dashboard_analyst_player_season_stats
  GROUP BY season, team, player_id, role
),
positioned AS (
  SELECT
    *,
    CASE
      WHEN role = 'QB' THEN 'QB'
      WHEN role = 'Rusher' AND position IN ('RB', 'FB') THEN 'RB'
      WHEN role = 'Receiver' AND position = 'TE' THEN 'TE'
      WHEN role = 'Receiver' AND position = 'WR' THEN 'WR'
      ELSE role
    END AS position_group
  FROM grouped
)
SELECT
  dense_rank() OVER (
    PARTITION BY season, game_type, position_group
    ORDER BY
      CASE position_group
        WHEN 'QB' THEN passing_yards
        WHEN 'RB' THEN rushing_yards
        ELSE receiving_yards
      END DESC,
      CASE position_group
        WHEN 'QB' THEN passing_touchdowns
        WHEN 'RB' THEN rushing_touchdowns
        ELSE receiving_touchdowns
      END DESC,
      player_name
  ) AS rank,
  *
FROM positioned
WHERE (
    position_group = 'QB'
    AND pass_attempts >= 200
  )
  OR (
    position_group = 'RB'
    AND carries >= 100
  )
  OR (
    position_group IN ('WR', 'TE')
    AND targets >= 50
  );

CREATE OR REPLACE VIEW dashboard_analyst_team_season_media_summary AS
WITH record_context AS (
  SELECT
    season,
    game_type,
    team,
    sum(games)::integer AS games,
    sum(wins)::integer AS wins,
    sum(losses)::integer AS losses,
    sum(ties)::integer AS ties,
    sum(points_for)::integer AS points_for,
    sum(points_against)::integer AS points_against,
    sum(point_diff)::integer AS point_diff
  FROM dashboard_explorer_team_summaries
  GROUP BY season, game_type, team
  UNION ALL
  SELECT
    season,
    'All' AS game_type,
    team,
    sum(games)::integer,
    sum(wins)::integer,
    sum(losses)::integer,
    sum(ties)::integer,
    sum(points_for)::integer,
    sum(points_against)::integer,
    sum(point_diff)::integer
  FROM dashboard_explorer_team_summaries
  GROUP BY season, team
),
game_types AS (
  SELECT
    season,
    game_type,
    team,
    count(*) FILTER (WHERE play_type IS DISTINCT FROM 'no_play')::integer AS plays,
    sum(yards_gained)::integer AS yards,
    round(sum(yards_gained) / NULLIF(count(*) FILTER (WHERE play_type IS DISTINCT FROM 'no_play'), 0), 2) AS yards_per_play,
    round(avg(epa), 3) AS avg_epa,
    round(sum(epa), 2) AS total_epa,
    round(avg(success) * 100, 1) AS success_rate,
    round(sum(pass_attempt) * 100 / NULLIF(sum(pass_attempt) + sum(rush_attempt), 0), 1) AS pass_rate,
    round(sum(rush_attempt) * 100 / NULLIF(sum(pass_attempt) + sum(rush_attempt), 0), 1) AS rush_rate,
    sum(pass_attempt)::integer AS pass_attempts,
    sum(rush_attempt)::integer AS rush_attempts,
    sum(touchdown)::integer AS touchdowns,
    (sum(interception) + sum(fumble_lost))::integer AS turnovers,
    sum(sack)::integer AS sacks
  FROM dashboard_analyst_pbp_typed
  WHERE team IS NOT NULL
  GROUP BY season, game_type, team
  UNION ALL
  SELECT
    season,
    'All' AS game_type,
    team,
    count(*) FILTER (WHERE play_type IS DISTINCT FROM 'no_play')::integer,
    sum(yards_gained)::integer,
    round(sum(yards_gained) / NULLIF(count(*) FILTER (WHERE play_type IS DISTINCT FROM 'no_play'), 0), 2),
    round(avg(epa), 3),
    round(sum(epa), 2),
    round(avg(success) * 100, 1),
    round(sum(pass_attempt) * 100 / NULLIF(sum(pass_attempt) + sum(rush_attempt), 0), 1),
    round(sum(rush_attempt) * 100 / NULLIF(sum(pass_attempt) + sum(rush_attempt), 0), 1),
    sum(pass_attempt)::integer,
    sum(rush_attempt)::integer,
    sum(touchdown)::integer,
    (sum(interception) + sum(fumble_lost))::integer,
    sum(sack)::integer
  FROM dashboard_analyst_pbp_typed
  WHERE team IS NOT NULL
  GROUP BY season, team
)
SELECT
  g.season,
  g.game_type,
  g.team,
  COALESCE(o.team_name, g.team) AS team_name,
  o.conference,
  o.division,
  COALESCE(t.games, 0) AS games,
  COALESCE(t.wins, 0) AS wins,
  COALESCE(t.losses, 0) AS losses,
  COALESCE(t.ties, 0) AS ties,
  COALESCE(t.points_for, 0) AS points_for,
  COALESCE(t.points_against, 0) AS points_against,
  COALESCE(t.point_diff, 0) AS point_diff,
  g.plays,
  g.yards,
  g.yards_per_play,
  g.avg_epa,
  g.total_epa,
  g.success_rate,
  g.pass_rate,
  g.rush_rate,
  g.pass_attempts,
  g.rush_attempts,
  g.touchdowns,
  g.turnovers,
  g.sacks
FROM game_types g
LEFT JOIN dashboard_nfl_organizations o ON o.team = g.team
LEFT JOIN record_context t
  ON t.season = g.season
  AND t.game_type = g.game_type
  AND t.team = g.team;

CREATE OR REPLACE VIEW dashboard_analyst_team_all_seasons_summary AS
WITH grouped AS (
  SELECT
    game_type,
    team,
    count(DISTINCT season)::integer AS seasons,
    sum(games)::integer AS games,
    sum(wins)::integer AS wins,
    sum(losses)::integer AS losses,
    sum(ties)::integer AS ties,
    sum(points_for)::integer AS points_for,
    sum(points_against)::integer AS points_against,
    sum(point_diff)::integer AS point_diff
  FROM dashboard_explorer_team_summaries
  GROUP BY game_type, team
  UNION ALL
  SELECT
    'All' AS game_type,
    team,
    count(DISTINCT season)::integer AS seasons,
    sum(games)::integer AS games,
    sum(wins)::integer AS wins,
    sum(losses)::integer AS losses,
    sum(ties)::integer AS ties,
    sum(points_for)::integer AS points_for,
    sum(points_against)::integer AS points_against,
    sum(point_diff)::integer AS point_diff
  FROM dashboard_explorer_team_summaries
  GROUP BY team
)
SELECT
  g.game_type,
  g.team,
  COALESCE(o.team_name, g.team) AS team_name,
  o.conference,
  o.division,
  g.seasons,
  g.games,
  g.wins,
  g.losses,
  g.ties,
  g.points_for,
  g.points_against,
  g.point_diff,
  round((wins + (ties * 0.5)) * 100 / NULLIF(games, 0), 1) AS win_pct,
  round(points_for / NULLIF(games, 0), 1) AS points_per_game,
  round(points_against / NULLIF(games, 0), 1) AS points_allowed_per_game
FROM grouped g
LEFT JOIN dashboard_nfl_organizations o ON o.team = g.team;

CREATE MATERIALIZED VIEW dashboard_analyst_player_career_stats AS
WITH base AS (
  SELECT
    season,
    game_type,
    team,
    player_id,
    player_name,
    position,
    role,
    CASE
      WHEN role = 'QB' THEN 'QB'
      WHEN role = 'Rusher' AND position IN ('RB', 'FB') THEN 'RB'
      WHEN role = 'Receiver' AND position = 'TE' THEN 'TE'
      WHEN role = 'Receiver' AND position = 'WR' THEN 'WR'
      ELSE role
    END AS position_group,
    games,
    pass_attempts,
    completions,
    passing_yards,
    passing_touchdowns,
    interceptions,
    sacks,
    carries,
    rushing_yards,
    rushing_touchdowns,
    receptions,
    targets,
    receiving_yards,
    receiving_touchdowns,
    air_yards,
    yards_after_catch,
    explosive_runs,
    explosive_receptions,
    total_epa
  FROM dashboard_analyst_player_season_stats
),
grouped AS (
  SELECT
    game_type,
    player_id,
    max(player_name) AS player_name,
    max(position) AS position,
    role,
    position_group,
    min(season)::integer AS first_season,
    max(season)::integer AS last_season,
    count(DISTINCT season)::integer AS seasons,
    string_agg(DISTINCT team, ', ' ORDER BY team) AS teams,
    sum(games)::integer AS games,
    sum(pass_attempts)::integer AS pass_attempts,
    sum(completions)::integer AS completions,
    sum(passing_yards)::integer AS passing_yards,
    sum(passing_touchdowns)::integer AS passing_touchdowns,
    sum(interceptions)::integer AS interceptions,
    sum(sacks)::integer AS sacks,
    sum(carries)::integer AS carries,
    sum(rushing_yards)::integer AS rushing_yards,
    sum(rushing_touchdowns)::integer AS rushing_touchdowns,
    sum(receptions)::integer AS receptions,
    sum(targets)::integer AS targets,
    sum(receiving_yards)::integer AS receiving_yards,
    sum(receiving_touchdowns)::integer AS receiving_touchdowns,
    sum(air_yards)::integer AS air_yards,
    sum(yards_after_catch)::integer AS yards_after_catch,
    sum(explosive_runs)::integer AS explosive_runs,
    sum(explosive_receptions)::integer AS explosive_receptions,
    round(sum(total_epa), 2) AS total_epa
  FROM base
  GROUP BY game_type, player_id, role, position_group
  UNION ALL
  SELECT
    'All' AS game_type,
    player_id,
    max(player_name),
    max(position),
    role,
    position_group,
    min(season)::integer,
    max(season)::integer,
    count(DISTINCT season)::integer,
    string_agg(DISTINCT team, ', ' ORDER BY team),
    sum(games)::integer,
    sum(pass_attempts)::integer,
    sum(completions)::integer,
    sum(passing_yards)::integer,
    sum(passing_touchdowns)::integer,
    sum(interceptions)::integer,
    sum(sacks)::integer,
    sum(carries)::integer,
    sum(rushing_yards)::integer,
    sum(rushing_touchdowns)::integer,
    sum(receptions)::integer,
    sum(targets)::integer,
    sum(receiving_yards)::integer,
    sum(receiving_touchdowns)::integer,
    sum(air_yards)::integer,
    sum(yards_after_catch)::integer,
    sum(explosive_runs)::integer,
    sum(explosive_receptions)::integer,
    round(sum(total_epa), 2)
  FROM base
  GROUP BY player_id, role, position_group
)
SELECT
  *,
  round(completions * 100 / NULLIF(pass_attempts, 0), 1) AS completion_rate,
  round(passing_yards / NULLIF(pass_attempts, 0), 2) AS yards_per_pass_attempt,
  round(rushing_yards / NULLIF(carries, 0), 2) AS yards_per_carry,
  round(receptions * 100 / NULLIF(targets, 0), 1) AS catch_rate,
  round(receiving_yards / NULLIF(targets, 0), 2) AS yards_per_target,
  round(total_epa / NULLIF(pass_attempts + sacks, 0), 3) AS epa_per_dropback,
  round(total_epa / NULLIF(carries, 0), 3) AS epa_per_carry,
  round(total_epa / NULLIF(targets, 0), 3) AS epa_per_target
FROM grouped
WHERE position_group IN ('QB', 'RB', 'WR', 'TE');

CREATE INDEX IF NOT EXISTS idx_dashboard_analyst_player_career_stats_filter
ON dashboard_analyst_player_career_stats(game_type, position_group, player_id);

CREATE MATERIALIZED VIEW dashboard_analyst_position_career_leaders AS
SELECT
  dense_rank() OVER (
    PARTITION BY game_type, position_group
    ORDER BY
      CASE position_group
        WHEN 'QB' THEN passing_yards
        WHEN 'RB' THEN rushing_yards
        ELSE receiving_yards
      END DESC,
      CASE position_group
        WHEN 'QB' THEN passing_touchdowns
        WHEN 'RB' THEN rushing_touchdowns
        ELSE receiving_touchdowns
      END DESC,
      player_name
  ) AS rank,
  *
FROM dashboard_analyst_player_career_stats
WHERE (
    position_group = 'QB'
    AND pass_attempts >= 500
  )
  OR (
    position_group = 'RB'
    AND carries >= 250
  )
  OR (
    position_group IN ('WR', 'TE')
    AND targets >= 150
  );

CREATE INDEX IF NOT EXISTS idx_dashboard_analyst_position_career_leaders_filter
ON dashboard_analyst_position_career_leaders(game_type, position_group, rank);

CREATE OR REPLACE VIEW dashboard_analyst_team_situational_splits AS
SELECT
  p.season,
  p.team,
  s.split_type,
  s.split_value,
  count(*)::integer AS plays,
  round(avg(p.epa), 3) AS avg_epa,
  round(sum(p.epa), 2) AS total_epa,
  round(avg(p.success) * 100, 1) AS success_rate,
  round(sum(p.pass_attempt) * 100 / NULLIF(count(*), 0), 1) AS pass_rate,
  round(sum(p.rush_attempt) * 100 / NULLIF(count(*), 0), 1) AS rush_rate,
  round(sum(p.yards_gained) / NULLIF(count(*), 0), 2) AS yards_per_play,
  sum(p.touchdown)::integer AS touchdowns,
  (sum(p.interception) + sum(p.fumble_lost))::integer AS turnovers,
  sum(p.sack)::integer AS sacks
FROM dashboard_analyst_pbp_typed p
CROSS JOIN LATERAL (
  VALUES
    ('down', CASE WHEN p.down IS NOT NULL THEN p.down::text ELSE NULL END),
    (
      'distance',
      CASE
        WHEN p.yards_to_go IS NULL THEN NULL
        WHEN p.yards_to_go <= 3 THEN 'short'
        WHEN p.yards_to_go <= 7 THEN 'medium'
        ELSE 'long'
      END
    ),
    (
      'field_zone',
      CASE
        WHEN p.yardline_100 IS NULL THEN NULL
        WHEN p.yardline_100 <= 10 THEN 'goal_to_go_area'
        WHEN p.yardline_100 <= 20 THEN 'red_zone'
        WHEN p.yardline_100 >= 80 THEN 'backed_up'
        ELSE 'open_field'
      END
    ),
    (
      'score_state',
      CASE
        WHEN p.score_differential IS NULL THEN NULL
        WHEN p.score_differential > 0 THEN 'leading'
        WHEN p.score_differential < 0 THEN 'trailing'
        ELSE 'tied'
      END
    ),
    (
      'clock_state',
      CASE
        WHEN p.half_seconds_remaining IS NULL THEN NULL
        WHEN p.half_seconds_remaining <= 120 THEN 'two_minute'
        WHEN p.quarter = 4 AND p.game_seconds_remaining <= 300 THEN 'late_game'
        ELSE 'normal'
      END
    )
) AS s(split_type, split_value)
WHERE p.team IS NOT NULL
  AND p.play_type IS DISTINCT FROM 'no_play'
  AND s.split_value IS NOT NULL
GROUP BY p.season, p.team, s.split_type, s.split_value;

CREATE OR REPLACE VIEW dashboard_analyst_team_weekly_trends AS
SELECT
  season,
  week,
  team,
  count(*) FILTER (WHERE play_type IS DISTINCT FROM 'no_play')::integer AS plays,
  round(avg(epa), 3) AS avg_epa,
  round(sum(epa), 2) AS total_epa,
  round(avg(success) * 100, 1) AS success_rate,
  round(sum(pass_attempt) * 100 / NULLIF(count(*) FILTER (WHERE play_type IS DISTINCT FROM 'no_play'), 0), 1) AS pass_rate,
  round(sum(rush_attempt) * 100 / NULLIF(count(*) FILTER (WHERE play_type IS DISTINCT FROM 'no_play'), 0), 1) AS rush_rate,
  round(sum(yards_gained) / NULLIF(count(*) FILTER (WHERE play_type IS DISTINCT FROM 'no_play'), 0), 2) AS yards_per_play,
  count(*) FILTER (WHERE pass_attempt = 1 AND yards_gained >= 20)::integer AS explosive_passes,
  count(*) FILTER (WHERE rush_attempt = 1 AND yards_gained >= 10)::integer AS explosive_runs,
  sum(touchdown)::integer AS touchdowns,
  (sum(interception) + sum(fumble_lost))::integer AS turnovers,
  sum(sack)::integer AS sacks
FROM dashboard_analyst_pbp_typed
WHERE team IS NOT NULL
  AND week IS NOT NULL
GROUP BY season, week, team;

CREATE OR REPLACE VIEW dashboard_analyst_explosive_plays AS
SELECT
  season,
  week,
  game_id,
  play_id,
  team,
  opponent,
  quarter,
  down,
  yards_to_go,
  yardline_100,
  play_type,
  yards_gained,
  round(epa, 3) AS epa,
  round(wpa, 3) AS wpa,
  touchdown,
  description
FROM dashboard_analyst_pbp_typed
WHERE team IS NOT NULL
  AND (
    (pass_attempt = 1 AND yards_gained >= 20)
    OR (rush_attempt = 1 AND yards_gained >= 10)
  );

CREATE OR REPLACE VIEW dashboard_analyst_drive_summaries AS
SELECT
  season,
  week,
  game_id,
  team,
  opponent,
  drive_id,
  min(quarter) AS first_quarter,
  count(*) FILTER (WHERE play_type IS DISTINCT FROM 'no_play')::integer AS plays,
  sum(yards_gained)::integer AS yards,
  round(sum(epa), 2) AS total_epa,
  round(avg(epa), 3) AS avg_epa,
  max(touchdown)::integer AS touchdowns,
  (sum(interception) + sum(fumble_lost))::integer AS turnovers,
  sum(sack)::integer AS sacks,
  CASE
    WHEN count(*) FILTER (WHERE play_type IS DISTINCT FROM 'no_play') <= 3
      AND max(first_down) = 0
      AND max(touchdown) = 0
    THEN 1
    ELSE 0
  END AS three_and_out
FROM dashboard_analyst_pbp_typed
WHERE team IS NOT NULL
  AND drive_id IS NOT NULL
GROUP BY season, week, game_id, team, opponent, drive_id;

CREATE OR REPLACE VIEW dashboard_analyst_broadcast_notes AS
SELECT
  season,
  team,
  'identity' AS note_type,
  'Pass rate' AS note_label,
  concat(round(sum(pass_attempt) * 100 / NULLIF(sum(pass_attempt) + sum(rush_attempt), 0), 1), '% pass on designed run/pass plays') AS note,
  round(sum(pass_attempt) * 100 / NULLIF(sum(pass_attempt) + sum(rush_attempt), 0), 1) AS metric_value
FROM dashboard_analyst_pbp_typed
WHERE team IS NOT NULL
GROUP BY season, team
UNION ALL
SELECT
  season,
  team,
  'explosives' AS note_type,
  'Explosive plays' AS note_label,
  concat((count(*) FILTER (WHERE pass_attempt = 1 AND yards_gained >= 20) + count(*) FILTER (WHERE rush_attempt = 1 AND yards_gained >= 10))::integer, ' explosive plays') AS note,
  (count(*) FILTER (WHERE pass_attempt = 1 AND yards_gained >= 20) + count(*) FILTER (WHERE rush_attempt = 1 AND yards_gained >= 10))::numeric AS metric_value
FROM dashboard_analyst_pbp_typed
WHERE team IS NOT NULL
GROUP BY season, team
UNION ALL
SELECT
  season,
  team,
  'situational' AS note_type,
  'Late-game EPA' AS note_label,
  concat('Late-game EPA/play: ', round(avg(epa), 3)) AS note,
  round(avg(epa), 3) AS metric_value
FROM dashboard_analyst_pbp_typed
WHERE team IS NOT NULL
  AND quarter = 4
  AND game_seconds_remaining <= 300
  AND abs(score_differential) <= 8
GROUP BY season, team;
