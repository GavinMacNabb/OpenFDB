CREATE OR REPLACE VIEW dashboard_table_breakdown AS
WITH exact_rows AS (
  SELECT 'data_connections'::text AS table_name, count(*)::bigint AS row_count FROM data_connections
  UNION ALL
  SELECT 'download_runs'::text, count(*)::bigint FROM download_runs
  UNION ALL
  SELECT 'nflverse_records'::text, count(*)::bigint FROM nflverse_records
  UNION ALL
  SELECT 'rss_feed_items'::text, count(*)::bigint FROM rss_feed_items
  UNION ALL
  SELECT 'event_logs'::text, count(*)::bigint FROM event_logs
),
column_counts AS (
  SELECT
    table_name,
    count(*)::integer AS column_count
  FROM information_schema.columns
  WHERE table_schema = 'public'
  GROUP BY table_name
),
index_counts AS (
  SELECT
    tablename AS table_name,
    count(*)::integer AS index_count
  FROM pg_indexes
  WHERE schemaname = 'public'
  GROUP BY tablename
)
SELECT
  c.table_name,
  c.column_count,
  COALESCE(e.row_count, 0)::bigint AS row_count,
  COALESCE(i.index_count, 0)::integer AS index_count,
  pg_total_relation_size(format('%I.%I', 'public', c.table_name)::regclass)::bigint AS total_bytes,
  pg_size_pretty(pg_total_relation_size(format('%I.%I', 'public', c.table_name)::regclass)) AS total_size,
  s.last_vacuum,
  s.last_autovacuum,
  s.last_analyze,
  s.last_autoanalyze
FROM column_counts c
LEFT JOIN exact_rows e ON e.table_name = c.table_name
LEFT JOIN index_counts i ON i.table_name = c.table_name
LEFT JOIN pg_stat_user_tables s ON s.relname = c.table_name
WHERE c.table_name IN (
  'data_connections',
  'download_runs',
  'nflverse_records',
  'rss_feed_items',
  'event_logs'
)
ORDER BY row_count DESC, c.table_name;
