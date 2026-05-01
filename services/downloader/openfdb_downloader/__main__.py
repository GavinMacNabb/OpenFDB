from __future__ import annotations

import argparse
import csv
import gzip
import hashlib
import json
import logging
import os
import re
import sys
import tempfile
import time
from datetime import datetime, timezone
from pathlib import Path
from time import struct_time
from typing import Any, Iterable

import feedparser
import psycopg
import requests
from psycopg.types.json import Jsonb

LOGGER = logging.getLogger("openfdb.downloader")

DATASET_CONFIG = {
    "pbp": {
        "release_tag": "pbp",
        "asset_pattern": re.compile(r"^play_by_play_(?P<season>\d{4})\.csv(?:\.gz)?$"),
    },
    "schedules": {
        "release_tag": "schedules",
        "asset_pattern": re.compile(r"^games\.csv(?:\.gz)?$"),
    },
    "players": {
        "release_tag": "players",
        "asset_pattern": re.compile(r"^players\.csv(?:\.gz)?$"),
    },
    "rosters": {
        "release_tag": "rosters",
        "asset_pattern": re.compile(r"^roster_(?P<season>\d{4})\.csv(?:\.gz)?$"),
    },
}


def utc_now() -> datetime:
    return datetime.now(timezone.utc)


def env_bool(name: str, default: bool = False) -> bool:
    value = os.getenv(name)
    if value is None:
        return default
    return value.strip().lower() in {"1", "true", "yes", "y", "on"}


def split_csv_env(name: str, default: str = "") -> list[str]:
    value = os.getenv(name, default)
    return [item.strip() for item in value.split(",") if item.strip()]


def parse_seasons(raw: str | None) -> set[int] | None:
    if not raw:
        return None
    if raw.strip().lower() == "all":
        return None
    seasons: set[int] = set()
    for part in raw.split(","):
        part = part.strip()
        if not part:
            continue
        if "-" in part:
            start, end = part.split("-", 1)
            seasons.update(range(int(start), int(end) + 1))
        else:
            seasons.add(int(part))
    return seasons


def json_safe(value: Any) -> Any:
    if isinstance(value, dict):
        return {str(key): json_safe(item) for key, item in value.items()}
    if isinstance(value, list):
        return [json_safe(item) for item in value]
    if isinstance(value, tuple):
        if isinstance(value, struct_time):
            return datetime(*value[:6], tzinfo=timezone.utc).isoformat()
        return [json_safe(item) for item in value]
    return value


def configure_logging() -> None:
    logging.basicConfig(
        level=os.getenv("LOG_LEVEL", "INFO").upper(),
        format="%(asctime)s %(levelname)s %(name)s %(message)s",
        stream=sys.stdout,
    )


class App:
    def __init__(self) -> None:
        self.database_url = os.environ["DATABASE_URL"]
        self.elasticsearch_url = os.getenv("ELASTICSEARCH_URL", "").rstrip("/")
        self.elasticsearch_index = os.getenv("ELASTICSEARCH_INDEX", "openfdb-events")
        self.github_token = os.getenv("GITHUB_TOKEN")
        self.data_dir = Path(os.getenv("DOWNLOADER_DATA_DIR", "/data"))
        self.endpoint_timeout = float(os.getenv("DOWNLOADER_ENDPOINT_TIMEOUT_SECONDS", "30"))
        self.http = requests.Session()
        self.http.headers.update({"User-Agent": "OpenFDB downloader"})
        self.github_headers = {"Authorization": f"Bearer {self.github_token}"} if self.github_token else {}

    def connect(self) -> psycopg.Connection:
        for attempt in range(1, 31):
            try:
                return psycopg.connect(self.database_url)
            except psycopg.OperationalError:
                if attempt == 30:
                    raise
                time.sleep(2)
        raise RuntimeError("database connection retry loop failed")

    def log_event(
        self,
        conn: psycopg.Connection | None,
        level: str,
        event_type: str,
        message: str,
        run_id: str | None = None,
        metadata: dict[str, Any] | None = None,
    ) -> None:
        metadata = metadata or {}
        getattr(LOGGER, level.lower(), LOGGER.info)(message, extra={"event_type": event_type})
        event = {
            "@timestamp": utc_now().isoformat(),
            "level": level.upper(),
            "service": "openfdb-downloader",
            "event_type": event_type,
            "message": message,
            "run_id": run_id,
            "metadata": metadata,
        }
        if conn is not None:
            try:
                conn.execute(
                    """
                    INSERT INTO event_logs (level, service, event_type, message, run_id, metadata)
                    VALUES (%s, 'openfdb-downloader', %s, %s, %s, %s)
                    """,
                    (level.upper(), event_type, message, run_id, Jsonb(metadata)),
                )
                conn.commit()
            except Exception:
                conn.rollback()
                LOGGER.exception("failed to write event to Postgres")
        if self.elasticsearch_url:
            try:
                self.http.post(
                    f"{self.elasticsearch_url}/{self.elasticsearch_index}/_doc",
                    json=event,
                    timeout=10,
                ).raise_for_status()
            except Exception:
                LOGGER.exception("failed to write event to Elasticsearch")

    def create_run(
        self,
        conn: psycopg.Connection,
        source_name: str,
        source_type: str,
        dataset: str | None = None,
        season: int | None = None,
        source_url: str | None = None,
        release_tag: str | None = None,
        asset_name: str | None = None,
        metadata: dict[str, Any] | None = None,
    ) -> str:
        row = conn.execute(
            """
            INSERT INTO download_runs
              (source_name, source_type, dataset, season, source_url, release_tag, asset_name, metadata)
            VALUES (%s, %s, %s, %s, %s, %s, %s, %s)
            RETURNING id
            """,
            (
                source_name,
                source_type,
                dataset,
                season,
                source_url,
                release_tag,
                asset_name,
                Jsonb(metadata or {}),
            ),
        ).fetchone()
        conn.commit()
        return str(row[0])

    def asset_already_imported(
        self,
        conn: psycopg.Connection,
        dataset: str,
        season: int | None,
        asset_name: str,
        asset_updated_at: str | None,
    ) -> bool:
        if not asset_updated_at:
            return False
        row = conn.execute(
            """
            SELECT 1
            FROM download_runs
            WHERE source_name = 'nflverse'
              AND source_type = 'github_release'
              AND dataset = %s
              AND COALESCE(season, 0) = %s
              AND asset_name = %s
              AND status = 'succeeded'
              AND metadata->>'asset_updated_at' = %s
            LIMIT 1
            """,
            (dataset, season or 0, asset_name, asset_updated_at),
        ).fetchone()
        return row is not None

    def finish_run(
        self,
        conn: psycopg.Connection,
        run_id: str,
        status: str,
        records_seen: int,
        records_upserted: int,
        file_sha256: str | None = None,
        error_message: str | None = None,
    ) -> None:
        conn.execute(
            """
            UPDATE download_runs
            SET status = %s,
                records_seen = %s,
                records_upserted = %s,
                file_sha256 = %s,
                error_message = %s,
                finished_at = now()
            WHERE id = %s
            """,
            (status, records_seen, records_upserted, file_sha256, error_message, run_id),
        )
        conn.commit()

    def set_connection_status(
        self,
        conn: psycopg.Connection,
        name: str,
        status: str,
        metadata: dict[str, Any] | None = None,
    ) -> None:
        conn.execute(
            """
            INSERT INTO data_connections (name, source_type, status, last_synced_at, metadata)
            VALUES (%s, %s, %s, now(), %s)
            ON CONFLICT (name) DO UPDATE
            SET status = EXCLUDED.status,
                last_synced_at = EXCLUDED.last_synced_at,
                metadata = data_connections.metadata || EXCLUDED.metadata,
                updated_at = now()
            """,
            (name, name, status, Jsonb(metadata or {})),
        )
        conn.commit()

    def endpoint_metadata(
        self,
        url: str,
        response: requests.Response | None = None,
        error: str | None = None,
        extra: dict[str, Any] | None = None,
    ) -> dict[str, Any]:
        metadata: dict[str, Any] = {
            "last_endpoint_url": url,
            "last_endpoint_checked_at": utc_now().isoformat(),
        }
        if response is not None:
            metadata.update(
                {
                    "last_endpoint_status_code": response.status_code,
                    "last_endpoint_content_type": response.headers.get("content-type"),
                }
            )
        if error:
            metadata["last_endpoint_error"] = error
        if extra:
            metadata.update(extra)
        return metadata

    def fetch_endpoint(
        self,
        conn: psycopg.Connection,
        connection_name: str,
        url: str,
        metadata: dict[str, Any] | None = None,
        headers: dict[str, str] | None = None,
    ) -> requests.Response:
        try:
            response = self.http.get(url, timeout=self.endpoint_timeout, headers=headers)
            response.raise_for_status()
            self.set_connection_status(
                conn,
                connection_name,
                "connected",
                self.endpoint_metadata(url, response, extra=metadata),
            )
            self.log_event(
                conn,
                "INFO",
                "endpoint_check_succeeded",
                f"Endpoint check succeeded for {connection_name}",
                metadata=self.endpoint_metadata(url, response, extra=metadata),
            )
            return response
        except Exception as exc:
            self.set_connection_status(
                conn,
                connection_name,
                "failed",
                self.endpoint_metadata(url, error=str(exc), extra=metadata),
            )
            self.log_event(
                conn,
                "ERROR",
                "endpoint_check_failed",
                f"Endpoint check failed for {connection_name}: {exc}",
                metadata=self.endpoint_metadata(url, error=str(exc), extra=metadata),
            )
            raise

    def github_release_url(self, repo: str, tag: str) -> str:
        return f"https://api.github.com/repos/{repo}/releases/tags/{tag}"

    def get_release(self, conn: psycopg.Connection, repo: str, tag: str) -> dict[str, Any]:
        response = self.fetch_endpoint(
            conn=conn,
            connection_name="nflverse",
            url=self.github_release_url(repo, tag),
            metadata={"repo": repo, "release_tag": tag},
            headers=self.github_headers,
        )
        return response.json()

    def download_asset(self, url: str, dataset: str, asset_name: str) -> tuple[Path, str]:
        target_dir = self.data_dir / "nflverse" / dataset
        target_dir.mkdir(parents=True, exist_ok=True)
        suffix = "".join(Path(asset_name).suffixes) or ".csv"
        fd, temp_name = tempfile.mkstemp(prefix=f"{dataset}-", suffix=suffix, dir=target_dir)
        os.close(fd)
        path = Path(temp_name)
        sha256 = hashlib.sha256()
        with self.http.get(url, stream=True, timeout=120) as response:
            response.raise_for_status()
            with path.open("wb") as handle:
                for chunk in response.iter_content(chunk_size=1024 * 1024):
                    if not chunk:
                        continue
                    handle.write(chunk)
                    sha256.update(chunk)
        return path, sha256.hexdigest()

    def iter_csv_rows(self, path: Path) -> Iterable[dict[str, str]]:
        if path.name.endswith(".gz"):
            with gzip.open(path, "rt", encoding="utf-8-sig", newline="") as handle:
                yield from csv.DictReader(handle)
            return
        with path.open("r", encoding="utf-8-sig", newline="") as handle:
            yield from csv.DictReader(handle)

    def record_key(self, dataset: str, season: int | None, row: dict[str, Any]) -> str:
        def first_value(*names: str) -> str | None:
            for name in names:
                value = row.get(name)
                if value not in (None, ""):
                    return str(value)
            return None

        if dataset == "pbp":
            game_id = first_value("game_id", "old_game_id")
            play_id = first_value("play_id")
            if game_id and play_id:
                return f"{game_id}:{play_id}"
        if dataset == "schedules":
            game_id = first_value("game_id", "old_game_id", "gsis")
            if game_id:
                return game_id
        if dataset == "players":
            player_id = first_value("gsis_id", "esb_id", "pfr_id", "sportradar_id")
            if player_id:
                return player_id
        if dataset == "rosters":
            player_id = first_value("gsis_id", "player_id", "pfr_id")
            team = first_value("team", "recent_team")
            if player_id:
                return f"{season or 'unknown'}:{team or 'unknown'}:{player_id}"

        canonical = json.dumps(row, sort_keys=True, separators=(",", ":"))
        return hashlib.sha256(canonical.encode("utf-8")).hexdigest()

    def row_hash(self, row: dict[str, Any]) -> str:
        canonical = json.dumps(row, sort_keys=True, separators=(",", ":"))
        return hashlib.sha256(canonical.encode("utf-8")).hexdigest()

    def upsert_nflverse_rows(
        self,
        conn: psycopg.Connection,
        run_id: str,
        dataset: str,
        season: int | None,
        source_url: str,
        release_tag: str,
        asset_name: str,
        rows: Iterable[dict[str, str]],
    ) -> tuple[int, int]:
        seen = 0
        upserted = 0
        storage_season = season or 0
        batch: list[tuple[Any, ...]] = []

        def flush() -> None:
            nonlocal upserted
            if not batch:
                return
            with conn.cursor() as cursor:
                cursor.executemany(
                    """
                    INSERT INTO nflverse_records
                      (dataset, season, source_key, row_hash, source_url, release_tag, asset_name, payload, import_run_id)
                    VALUES (%s, %s, %s, %s, %s, %s, %s, %s, %s)
                    ON CONFLICT (dataset, season, source_key) DO UPDATE
                    SET row_hash = EXCLUDED.row_hash,
                        source_url = EXCLUDED.source_url,
                        release_tag = EXCLUDED.release_tag,
                        asset_name = EXCLUDED.asset_name,
                        payload = EXCLUDED.payload,
                        import_run_id = EXCLUDED.import_run_id,
                        last_seen_at = now()
                    """,
                    batch,
                )
                upserted += cursor.rowcount
            conn.commit()
            batch.clear()

        for row in rows:
            seen += 1
            batch.append(
                (
                    dataset,
                    storage_season,
                    self.record_key(dataset, season, row),
                    self.row_hash(row),
                    source_url,
                    release_tag,
                    asset_name,
                    Jsonb(json_safe(row)),
                    run_id,
                )
            )
            if len(batch) >= 1000:
                flush()
        flush()
        return seen, upserted

    def import_nflverse_asset(
        self,
        conn: psycopg.Connection,
        dataset: str,
        release_tag: str,
        asset: dict[str, Any],
        season: int | None,
    ) -> None:
        asset_name = asset["name"]
        source_url = asset["browser_download_url"]
        run_id = self.create_run(
            conn,
            "nflverse",
            "github_release",
            dataset=dataset,
            season=season,
            source_url=source_url,
            release_tag=release_tag,
            asset_name=asset_name,
            metadata={"asset_updated_at": asset.get("updated_at"), "asset_size": asset.get("size")},
        )
        self.log_event(
            conn,
            "INFO",
            "nflverse_asset_started",
            f"Downloading nflverse {dataset} asset {asset_name}",
            run_id,
            {"dataset": dataset, "season": season, "asset": asset_name},
        )
        path: Path | None = None
        try:
            path, file_hash = self.download_asset(source_url, dataset, asset_name)
            seen, upserted = self.upsert_nflverse_rows(
                conn,
                run_id,
                dataset,
                season,
                source_url,
                release_tag,
                asset_name,
                self.iter_csv_rows(path),
            )
            self.finish_run(conn, run_id, "succeeded", seen, upserted, file_hash)
            self.set_connection_status(
                conn,
                "nflverse",
                "connected",
                {"last_dataset": dataset, "last_season": season, "last_asset": asset_name},
            )
            self.log_event(
                conn,
                "INFO",
                "nflverse_asset_finished",
                f"Imported {seen} rows from {asset_name}",
                run_id,
                {"records_seen": seen, "records_upserted": upserted, "sha256": file_hash},
            )
        except Exception as exc:
            conn.rollback()
            self.finish_run(conn, run_id, "failed", 0, 0, error_message=str(exc))
            self.set_connection_status(conn, "nflverse", "failed", {"last_error": str(exc)})
            self.log_event(conn, "ERROR", "nflverse_asset_failed", str(exc), run_id)
            raise
        finally:
            if path and env_bool("DOWNLOADER_KEEP_FILES", False) is False:
                path.unlink(missing_ok=True)

    def run_nflverse(
        self,
        conn: psycopg.Connection,
        datasets: list[str],
        seasons: set[int] | None,
        force: bool = False,
    ) -> None:
        repo = os.getenv("NFLVERSE_REPO", "nflverse/nflverse-data")
        for dataset in datasets:
            config = DATASET_CONFIG.get(dataset)
            if not config:
                self.log_event(conn, "WARNING", "nflverse_dataset_skipped", f"Unknown nflverse dataset {dataset}")
                continue
            release_tag = config["release_tag"]
            release = self.get_release(conn, repo, release_tag)
            pattern = config["asset_pattern"]
            matches_by_key: dict[tuple[int | None, str], dict[str, Any]] = {}
            for asset in release.get("assets", []):
                match = pattern.match(asset["name"])
                if not match:
                    continue
                season = int(match.group("season")) if "season" in match.groupdict() else None
                if season is not None and seasons is not None and season not in seasons:
                    continue
                normalized_name = asset["name"].removesuffix(".gz")
                key = (season, normalized_name)
                current = matches_by_key.get(key)
                if current is None or asset["name"].endswith(".gz"):
                    matches_by_key[key] = asset
            matches = [(season, asset) for (season, _), asset in matches_by_key.items()]
            if not matches:
                self.log_event(
                    conn,
                    "WARNING",
                    "nflverse_no_assets",
                    f"No matching assets found for {dataset}",
                    metadata={"repo": repo, "release_tag": release_tag},
                )
                continue
            for season, asset in sorted(matches, key=lambda item: (item[0] or 0, item[1]["name"])):
                if not force and self.asset_already_imported(
                    conn,
                    dataset,
                    season,
                    asset["name"],
                    asset.get("updated_at"),
                ):
                    self.log_event(
                        conn,
                        "INFO",
                        "nflverse_asset_skipped",
                        f"Skipping unchanged nflverse asset {asset['name']}",
                        metadata={"dataset": dataset, "season": season, "asset": asset["name"]},
                    )
                    continue
                self.import_nflverse_asset(conn, dataset, release_tag, asset, season)

    def run_rss(self, conn: psycopg.Connection, feed_urls: list[str]) -> None:
        if not feed_urls:
            self.log_event(conn, "INFO", "rss_skipped", "RSS feed list is empty")
            return
        for feed_url in feed_urls:
            run_id = self.create_run(conn, "rss", "rss", source_url=feed_url)
            seen = 0
            upserted = 0
            try:
                response = self.fetch_endpoint(conn, "rss", feed_url)
                parsed = feedparser.parse(response.content)
                feed_title = parsed.feed.get("title")
                for entry in parsed.entries:
                    seen += 1
                    item_id = entry.get("id") or entry.get("guid") or entry.get("link") or entry.get("title")
                    published = entry.get("published_parsed") or entry.get("updated_parsed")
                    published_at = None
                    if published:
                        published_at = datetime(*published[:6], tzinfo=timezone.utc)
                    result = conn.execute(
                        """
                        INSERT INTO rss_feed_items
                          (feed_url, feed_title, item_id, title, link, published_at, summary, payload)
                        VALUES (%s, %s, %s, %s, %s, %s, %s, %s)
                        ON CONFLICT (feed_url, item_id) DO UPDATE
                        SET feed_title = EXCLUDED.feed_title,
                            title = EXCLUDED.title,
                            link = EXCLUDED.link,
                            published_at = EXCLUDED.published_at,
                            summary = EXCLUDED.summary,
                            payload = EXCLUDED.payload,
                            last_seen_at = now()
                        """,
                        (
                            feed_url,
                            feed_title,
                            item_id,
                            entry.get("title"),
                            entry.get("link"),
                            published_at,
                            entry.get("summary"),
                            Jsonb(json_safe(dict(entry))),
                        ),
                    )
                    upserted += result.rowcount
                conn.commit()
                self.finish_run(conn, run_id, "succeeded", seen, upserted)
                self.set_connection_status(conn, "rss", "connected", {"last_feed_url": feed_url})
                self.log_event(conn, "INFO", "rss_feed_finished", f"Imported {seen} RSS items", run_id)
            except Exception as exc:
                conn.rollback()
                self.finish_run(conn, run_id, "failed", seen, upserted, error_message=str(exc))
                self.set_connection_status(conn, "rss", "failed", {"last_error": str(exc)})
                self.log_event(conn, "ERROR", "rss_feed_failed", str(exc), run_id)
                raise

    def run_once(
        self,
        datasets: list[str],
        seasons: set[int] | None,
        feed_urls: list[str],
        nflverse: bool = True,
        rss: bool = True,
        force: bool = False,
    ) -> None:
        with self.connect() as conn:
            self.set_connection_status(conn, "elasticsearch", "connected", {"url": self.elasticsearch_url})
            self.log_event(conn, "INFO", "downloader_run_started", "Downloader run started")
            if nflverse:
                self.run_nflverse(conn, datasets, seasons, force=force)
            if rss:
                self.run_rss(conn, feed_urls)
            self.log_event(conn, "INFO", "downloader_run_finished", "Downloader run finished")


def build_parser() -> argparse.ArgumentParser:
    parser = argparse.ArgumentParser(description="OpenFDB downloader")
    subparsers = parser.add_subparsers(dest="command", required=True)

    run_parser = subparsers.add_parser("run", help="run the downloader once")
    run_parser.add_argument("--datasets", default=os.getenv("NFLVERSE_DATASETS", "pbp,schedules,players,rosters"))
    run_parser.add_argument("--seasons", default=os.getenv("NFLVERSE_SEASONS", "1999-2026"))
    run_parser.add_argument("--rss-feeds", default=os.getenv("RSS_FEED_URLS", ""))
    run_parser.add_argument("--nflverse-only", action="store_true")
    run_parser.add_argument("--rss-only", action="store_true")
    run_parser.add_argument("--force", action="store_true", help="import nflverse assets even if release metadata is unchanged")

    subparsers.add_parser("scheduler", help="run daily according to DOWNLOADER_INTERVAL_HOURS")
    return parser


def main() -> int:
    configure_logging()
    parser = build_parser()
    args = parser.parse_args()
    app = App()

    if args.command == "run":
        datasets = [item.strip() for item in args.datasets.split(",") if item.strip()]
        app.run_once(
            datasets=datasets,
            seasons=parse_seasons(args.seasons),
            feed_urls=[item.strip() for item in args.rss_feeds.split(",") if item.strip()],
            nflverse=not args.rss_only,
            rss=not args.nflverse_only,
            force=args.force,
        )
        return 0

    datasets = split_csv_env("NFLVERSE_DATASETS", "pbp,schedules,players,rosters")
    feed_urls = split_csv_env("RSS_FEED_URLS", "")
    seasons = parse_seasons(os.getenv("NFLVERSE_SEASONS", "1999-2026"))
    interval_seconds = int(float(os.getenv("DOWNLOADER_INTERVAL_HOURS", "24")) * 3600)
    force = env_bool("DOWNLOADER_FORCE", False)

    if env_bool("DOWNLOADER_RUN_ON_START", False):
        app.run_once(datasets=datasets, seasons=seasons, feed_urls=feed_urls, force=force)

    while True:
        LOGGER.info("sleeping for %s seconds before next downloader run", interval_seconds)
        time.sleep(interval_seconds)
        try:
            app.run_once(datasets=datasets, seasons=seasons, feed_urls=feed_urls, force=force)
        except Exception:
            LOGGER.exception("scheduled downloader run failed")


if __name__ == "__main__":
    raise SystemExit(main())
