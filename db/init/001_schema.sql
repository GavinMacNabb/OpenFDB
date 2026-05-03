CREATE EXTENSION IF NOT EXISTS pgcrypto;

CREATE TABLE IF NOT EXISTS data_connections (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  name text NOT NULL UNIQUE,
  source_type text NOT NULL,
  status text NOT NULL DEFAULT 'not_connected',
  last_synced_at timestamptz,
  metadata jsonb NOT NULL DEFAULT '{}'::jsonb,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);

CREATE TABLE IF NOT EXISTS download_runs (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  source_name text NOT NULL,
  source_type text NOT NULL,
  dataset text,
  season integer,
  source_url text,
  release_tag text,
  asset_name text,
  status text NOT NULL DEFAULT 'started',
  file_sha256 text,
  records_seen integer NOT NULL DEFAULT 0,
  records_upserted integer NOT NULL DEFAULT 0,
  started_at timestamptz NOT NULL DEFAULT now(),
  finished_at timestamptz,
  error_message text,
  metadata jsonb NOT NULL DEFAULT '{}'::jsonb
);

CREATE TABLE IF NOT EXISTS nflverse_records (
  id bigserial PRIMARY KEY,
  dataset text NOT NULL,
  season integer NOT NULL DEFAULT 0,
  source_key text NOT NULL,
  row_hash text NOT NULL,
  source_url text NOT NULL,
  release_tag text,
  asset_name text,
  payload jsonb NOT NULL,
  import_run_id uuid REFERENCES download_runs(id) ON DELETE SET NULL,
  first_seen_at timestamptz NOT NULL DEFAULT now(),
  last_seen_at timestamptz NOT NULL DEFAULT now(),
  UNIQUE (dataset, season, source_key)
);

CREATE TABLE IF NOT EXISTS rss_feed_items (
  id bigserial PRIMARY KEY,
  feed_url text NOT NULL,
  feed_title text,
  item_id text NOT NULL,
  title text,
  link text,
  published_at timestamptz,
  summary text,
  payload jsonb NOT NULL,
  first_seen_at timestamptz NOT NULL DEFAULT now(),
  last_seen_at timestamptz NOT NULL DEFAULT now(),
  UNIQUE (feed_url, item_id)
);

CREATE TABLE IF NOT EXISTS event_logs (
  id bigserial PRIMARY KEY,
  event_time timestamptz NOT NULL DEFAULT now(),
  level text NOT NULL,
  service text NOT NULL,
  event_type text NOT NULL,
  message text NOT NULL,
  run_id uuid REFERENCES download_runs(id) ON DELETE SET NULL,
  metadata jsonb NOT NULL DEFAULT '{}'::jsonb
);

CREATE INDEX IF NOT EXISTS idx_data_connections_status ON data_connections(status);
CREATE INDEX IF NOT EXISTS idx_download_runs_started ON download_runs(started_at DESC);
CREATE INDEX IF NOT EXISTS idx_download_runs_source ON download_runs(source_name, source_type, dataset, season);
CREATE INDEX IF NOT EXISTS idx_nflverse_records_dataset_season ON nflverse_records(dataset, season);
CREATE INDEX IF NOT EXISTS idx_nflverse_records_payload_gin ON nflverse_records USING gin(payload);
CREATE INDEX IF NOT EXISTS idx_nflverse_records_pbp_season_team ON nflverse_records(season, (payload->>'posteam')) WHERE dataset = 'pbp';
CREATE INDEX IF NOT EXISTS idx_nflverse_records_pbp_season_week_team ON nflverse_records(season, (payload->>'week'), (payload->>'posteam')) WHERE dataset = 'pbp';
CREATE INDEX IF NOT EXISTS idx_nflverse_records_pbp_passer_player ON nflverse_records(season, (payload->>'passer_player_id')) WHERE dataset = 'pbp';
CREATE INDEX IF NOT EXISTS idx_nflverse_records_pbp_rusher_player ON nflverse_records(season, (payload->>'rusher_player_id')) WHERE dataset = 'pbp';
CREATE INDEX IF NOT EXISTS idx_nflverse_records_pbp_receiver_player ON nflverse_records(season, (payload->>'receiver_player_id')) WHERE dataset = 'pbp';
CREATE INDEX IF NOT EXISTS idx_rss_feed_items_published ON rss_feed_items(published_at DESC);
CREATE INDEX IF NOT EXISTS idx_event_logs_time ON event_logs(event_time DESC);
CREATE INDEX IF NOT EXISTS idx_event_logs_metadata_gin ON event_logs USING gin(metadata);

INSERT INTO data_connections (name, source_type, status, metadata)
VALUES
  ('nflverse', 'github_release', 'not_connected', '{"repo":"nflverse/nflverse-data","datasets":["pbp","schedules","players","rosters"]}'::jsonb),
  ('rss', 'rss', 'not_connected', '{}'::jsonb),
  ('elasticsearch', 'logging', 'not_connected', '{}'::jsonb)
ON CONFLICT (name) DO UPDATE
SET
  source_type = EXCLUDED.source_type,
  metadata = data_connections.metadata || EXCLUDED.metadata,
  updated_at = now();
