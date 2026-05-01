CREATE OR REPLACE VIEW dashboard_dataset_totals AS
SELECT
  dataset,
  count(*)::bigint AS stored_rows,
  min(NULLIF(season, 0)) AS first_season,
  max(NULLIF(season, 0)) AS latest_season,
  max(last_seen_at) AS last_seen_at
FROM nflverse_records
GROUP BY dataset;

CREATE OR REPLACE VIEW dashboard_daily_ingest AS
SELECT
  date_trunc('day', finished_at) AS day,
  COALESCE(dataset, source_name) AS dataset,
  sum(records_seen)::bigint AS rows_downloaded,
  count(*)::integer AS run_count
FROM download_runs
WHERE status = 'succeeded'
  AND finished_at IS NOT NULL
GROUP BY 1, 2;

CREATE OR REPLACE VIEW dashboard_weekly_ingest AS
SELECT
  date_trunc('week', finished_at) AS week,
  COALESCE(dataset, source_name) AS dataset,
  sum(records_seen)::bigint AS rows_downloaded,
  count(*)::integer AS run_count
FROM download_runs
WHERE status = 'succeeded'
  AND finished_at IS NOT NULL
GROUP BY 1, 2;

CREATE OR REPLACE VIEW dashboard_weekly_growth AS
WITH weekly AS (
  SELECT
    date_trunc('week', finished_at) AS week,
    sum(records_seen)::numeric AS rows_downloaded
  FROM download_runs
  WHERE status = 'succeeded'
    AND finished_at IS NOT NULL
  GROUP BY 1
),
lagged AS (
  SELECT
    week,
    rows_downloaded,
    lag(rows_downloaded) OVER (ORDER BY week) AS previous_rows
  FROM weekly
)
SELECT
  week,
  rows_downloaded,
  previous_rows,
  CASE
    WHEN previous_rows IS NULL THEN NULL
    WHEN previous_rows = 0 AND rows_downloaded > 0 THEN 100
    WHEN previous_rows = 0 THEN 0
    ELSE round(((rows_downloaded - previous_rows) / previous_rows) * 100, 2)
  END AS pct_change
FROM lagged;
