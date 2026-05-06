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
DROP VIEW IF EXISTS dashboard_explorer_games_named;
DROP VIEW IF EXISTS dashboard_explorer_team_pbp_stats;
DROP VIEW IF EXISTS dashboard_explorer_teams;
DROP VIEW IF EXISTS dashboard_explorer_team_summaries;
DROP VIEW IF EXISTS dashboard_explorer_rosters;
DROP VIEW IF EXISTS dashboard_explorer_games;
DROP VIEW IF EXISTS dashboard_nfl_organizations;
DROP VIEW IF EXISTS dashboard_explorer_seasons;

CREATE OR REPLACE VIEW dashboard_explorer_seasons AS
SELECT DISTINCT season
FROM (
  SELECT
    CASE
      WHEN dataset IN ('pbp', 'rosters') AND season <> 0 THEN season
      WHEN payload->>'season' ~ '^\d{4}$' THEN (payload->>'season')::integer
      ELSE NULL
    END AS season
  FROM nflverse_records
) seasons
WHERE season IS NOT NULL;

CREATE OR REPLACE VIEW dashboard_nfl_organizations AS
SELECT *
FROM (
  VALUES
    (1, 1, 1, 'ARI', 'Arizona Cardinals', 'NFC', 'West'),
    (2, 1, 2, 'ATL', 'Atlanta Falcons', 'NFC', 'South'),
    (3, 1, 3, 'BAL', 'Baltimore Ravens', 'AFC', 'North'),
    (4, 1, 4, 'BUF', 'Buffalo Bills', 'AFC', 'East'),
    (5, 2, 1, 'CAR', 'Carolina Panthers', 'NFC', 'South'),
    (6, 2, 2, 'CHI', 'Chicago Bears', 'NFC', 'North'),
    (7, 2, 3, 'CIN', 'Cincinnati Bengals', 'AFC', 'North'),
    (8, 2, 4, 'CLE', 'Cleveland Browns', 'AFC', 'North'),
    (9, 3, 1, 'DAL', 'Dallas Cowboys', 'NFC', 'East'),
    (10, 3, 2, 'DEN', 'Denver Broncos', 'AFC', 'West'),
    (11, 3, 3, 'DET', 'Detroit Lions', 'NFC', 'North'),
    (12, 3, 4, 'GB', 'Green Bay Packers', 'NFC', 'North'),
    (13, 4, 1, 'HOU', 'Houston Texans', 'AFC', 'South'),
    (14, 4, 2, 'IND', 'Indianapolis Colts', 'AFC', 'South'),
    (15, 4, 3, 'JAX', 'Jacksonville Jaguars', 'AFC', 'South'),
    (16, 4, 4, 'KC', 'Kansas City Chiefs', 'AFC', 'West'),
    (17, 5, 1, 'LAC', 'LA Chargers', 'AFC', 'West'),
    (18, 5, 2, 'LA', 'LA Rams', 'NFC', 'West'),
    (19, 5, 3, 'LV', 'Las Vegas Raiders', 'AFC', 'West'),
    (20, 5, 4, 'MIA', 'Miami Dolphins', 'AFC', 'East'),
    (21, 6, 1, 'MIN', 'Minnesota Vikings', 'NFC', 'North'),
    (22, 6, 2, 'NE', 'New England Patriots', 'AFC', 'East'),
    (23, 6, 3, 'NO', 'New Orleans Saints', 'NFC', 'South'),
    (24, 6, 4, 'NYG', 'New York Giants', 'NFC', 'East'),
    (25, 7, 1, 'NYJ', 'New York Jets', 'AFC', 'East'),
    (26, 7, 2, 'PHI', 'Philadelphia Eagles', 'NFC', 'East'),
    (27, 7, 3, 'PIT', 'Pittsburgh Steelers', 'AFC', 'North'),
    (28, 7, 4, 'SEA', 'Seattle Seahawks', 'NFC', 'West'),
    (29, 8, 1, 'SF', 'San Francisco 49ers', 'NFC', 'West'),
    (30, 8, 2, 'TB', 'Tampa Bay Buccaneers', 'NFC', 'South'),
    (31, 8, 3, 'TEN', 'Tennessee Titans', 'AFC', 'South'),
    (32, 8, 4, 'WAS', 'Washington Commanders', 'NFC', 'East')
) AS teams(sort_order, grid_row, grid_col, team, team_name, conference, division);

CREATE OR REPLACE VIEW dashboard_explorer_games AS
SELECT
  CASE
    WHEN payload->>'season' ~ '^\d{4}$' THEN (payload->>'season')::integer
    ELSE NULL
  END AS season,
  CASE
    WHEN payload->>'week' ~ '^\d+$' THEN (payload->>'week')::integer
    ELSE NULL
  END AS week,
  COALESCE(NULLIF(payload->>'game_type', ''), NULLIF(payload->>'season_type', ''), 'REG') AS game_type,
  NULLIF(payload->>'game_id', '') AS game_id,
  CASE
    WHEN payload->>'gameday' ~ '^\d{4}-\d{2}-\d{2}$' THEN (payload->>'gameday')::date
    ELSE NULL
  END AS gameday,
  NULLIF(payload->>'weekday', '') AS weekday,
  NULLIF(payload->>'away_team', '') AS away_team,
  NULLIF(payload->>'home_team', '') AS home_team,
  CASE
    WHEN payload->>'away_score' ~ '^-?\d+$' THEN (payload->>'away_score')::integer
    ELSE NULL
  END AS away_score,
  CASE
    WHEN payload->>'home_score' ~ '^-?\d+$' THEN (payload->>'home_score')::integer
    ELSE NULL
  END AS home_score,
  CASE
    WHEN payload->>'home_score' ~ '^-?\d+$'
      AND payload->>'away_score' ~ '^-?\d+$'
      AND (payload->>'home_score')::integer > (payload->>'away_score')::integer
    THEN NULLIF(payload->>'home_team', '')
    WHEN payload->>'home_score' ~ '^-?\d+$'
      AND payload->>'away_score' ~ '^-?\d+$'
      AND (payload->>'away_score')::integer > (payload->>'home_score')::integer
    THEN NULLIF(payload->>'away_team', '')
    ELSE NULL
  END AS winning_team,
  CASE
    WHEN payload->>'home_score' ~ '^-?\d+$' AND payload->>'away_score' ~ '^-?\d+$'
    THEN (payload->>'home_score')::integer + (payload->>'away_score')::integer
    ELSE NULL
  END AS total_score
FROM nflverse_records
WHERE dataset = 'schedules'
  AND payload->>'season' ~ '^\d{4}$';

CREATE OR REPLACE VIEW dashboard_explorer_rosters AS
SELECT
  COALESCE(
    NULLIF(season, 0),
    CASE
      WHEN payload->>'season' ~ '^\d{4}$' THEN (payload->>'season')::integer
      ELSE NULL
    END
  ) AS season,
  NULLIF(COALESCE(payload->>'team', payload->>'recent_team'), '') AS team,
  NULLIF(COALESCE(payload->>'gsis_id', payload->>'player_id', payload->>'pfr_id'), '') AS player_id,
  NULLIF(COALESCE(payload->>'player_name', payload->>'full_name', payload->>'display_name', payload->>'football_name'), '') AS player_name,
  NULLIF(payload->>'position', '') AS position,
  CASE
    WHEN payload->>'jersey_number' ~ '^\d+$' THEN (payload->>'jersey_number')::integer
    ELSE NULL
  END AS jersey_number,
  NULLIF(payload->>'status', '') AS status,
  NULLIF(payload->>'birth_date', '') AS birth_date,
  CASE
    WHEN payload->>'height' ~ '^\d+$' THEN (payload->>'height')::integer
    ELSE NULL
  END AS height,
  CASE
    WHEN payload->>'weight' ~ '^\d+$' THEN (payload->>'weight')::integer
    ELSE NULL
  END AS weight,
  NULLIF(payload->>'college', '') AS college
FROM nflverse_records
WHERE dataset = 'rosters';

CREATE OR REPLACE VIEW dashboard_explorer_team_summaries AS
WITH game_team_rows AS (
  SELECT
    season,
    game_type,
    week,
    game_id,
    home_team AS team,
    away_team AS opponent,
    home_score AS points_for,
    away_score AS points_against,
    CASE
      WHEN home_score > away_score THEN 1
      ELSE 0
    END AS wins,
    CASE
      WHEN home_score < away_score THEN 1
      ELSE 0
    END AS losses,
    CASE
      WHEN home_score = away_score THEN 1
      ELSE 0
    END AS ties
  FROM dashboard_explorer_games
  WHERE home_team IS NOT NULL
  UNION ALL
  SELECT
    season,
    game_type,
    week,
    game_id,
    away_team AS team,
    home_team AS opponent,
    away_score AS points_for,
    home_score AS points_against,
    CASE
      WHEN away_score > home_score THEN 1
      ELSE 0
    END AS wins,
    CASE
      WHEN away_score < home_score THEN 1
      ELSE 0
    END AS losses,
    CASE
      WHEN away_score = home_score THEN 1
      ELSE 0
    END AS ties
  FROM dashboard_explorer_games
  WHERE away_team IS NOT NULL
),
roster_counts AS (
  SELECT
    season,
    team,
    count(*)::integer AS rostered_players
  FROM dashboard_explorer_rosters
  WHERE season IS NOT NULL
    AND team IS NOT NULL
  GROUP BY season, team
)
SELECT
  g.season,
  g.team,
  g.game_type,
  count(*)::integer AS games,
  sum(g.wins)::integer AS wins,
  sum(g.losses)::integer AS losses,
  sum(g.ties)::integer AS ties,
  sum(COALESCE(g.points_for, 0))::integer AS points_for,
  sum(COALESCE(g.points_against, 0))::integer AS points_against,
  (sum(COALESCE(g.points_for, 0)) - sum(COALESCE(g.points_against, 0)))::integer AS point_diff,
  COALESCE(max(r.rostered_players), 0)::integer AS rostered_players
FROM game_team_rows g
LEFT JOIN roster_counts r ON r.season = g.season AND r.team = g.team
GROUP BY g.season, g.team, g.game_type;

CREATE OR REPLACE VIEW dashboard_explorer_teams AS
SELECT
  s.season,
  s.team,
  COALESCE(max(o.team_name), s.team) AS team_name,
  max(o.conference) AS conference,
  max(o.division) AS division,
  sum(games)::integer AS games,
  sum(wins)::integer AS wins,
  sum(losses)::integer AS losses,
  sum(ties)::integer AS ties,
  sum(points_for)::integer AS points_for,
  sum(points_against)::integer AS points_against,
  sum(point_diff)::integer AS point_diff,
  max(rostered_players)::integer AS rostered_players
FROM dashboard_explorer_team_summaries s
LEFT JOIN dashboard_nfl_organizations o ON o.team = s.team
GROUP BY s.season, s.team;

CREATE OR REPLACE VIEW dashboard_explorer_games_named AS
SELECT
  g.*,
  COALESCE(away.team_name, g.away_team) AS away_team_name,
  COALESCE(home.team_name, g.home_team) AS home_team_name,
  COALESCE(winner.team_name, g.winning_team) AS winning_team_name
FROM dashboard_explorer_games g
LEFT JOIN dashboard_nfl_organizations away ON away.team = g.away_team
LEFT JOIN dashboard_nfl_organizations home ON home.team = g.home_team
LEFT JOIN dashboard_nfl_organizations winner ON winner.team = g.winning_team;

CREATE OR REPLACE VIEW dashboard_explorer_team_pbp_stats AS
WITH typed AS (
  SELECT
    season,
    NULLIF(payload->>'posteam', '') AS team,
    NULLIF(payload->>'play_type', '') AS play_type,
    CASE
      WHEN payload->>'yards_gained' ~ '^-?\d+(\.\d+)?$' THEN (payload->>'yards_gained')::numeric
      ELSE 0
    END AS yards_gained,
    CASE
      WHEN payload->>'epa' ~ '^-?\d+(\.\d+)?$' THEN (payload->>'epa')::numeric
      ELSE NULL
    END AS epa,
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
    END AS fumble_lost
  FROM nflverse_records
  WHERE dataset = 'pbp'
    AND season <> 0
    AND NULLIF(payload->>'posteam', '') IS NOT NULL
)
SELECT
  season,
  team,
  count(*) FILTER (WHERE play_type IS DISTINCT FROM 'no_play')::integer AS plays,
  sum(yards_gained)::integer AS yards,
  round(avg(epa), 3) AS avg_epa,
  round(sum(epa), 2) AS total_epa,
  sum(rush_attempt)::integer AS rush_attempts,
  sum(pass_attempt)::integer AS pass_attempts,
  sum(touchdown)::integer AS touchdowns,
  (sum(interception) + sum(fumble_lost))::integer AS turnovers,
  round(sum(yards_gained) / NULLIF(count(*) FILTER (WHERE play_type IS DISTINCT FROM 'no_play'), 0), 2) AS yards_per_play
FROM typed
GROUP BY season, team;
