DROP VIEW IF EXISTS dashboard_analyst_broadcast_notes;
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
  END AS sack
FROM nflverse_records
WHERE dataset = 'pbp'
  AND season <> 0;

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
