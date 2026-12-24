"""Import dated daily SQLite snapshots into the private unified database."""

import argparse
from contextlib import closing
from datetime import date
import hashlib
from pathlib import Path
import sqlite3

from database_schema import UNIFIED_MIGRATIONS, migrate


BASE_TABLES = {"forms", "offices", "processing_time"}
LAYOUTS = {
    1: BASE_TABLES,
    2: BASE_TABLES | {"form_types"},
    5: BASE_TABLES | {"form_types", "foia_processing_time"},
}


def snapshot_date(path):
    try:
        day = date.fromisoformat(path.stem)
    except ValueError:
        return None
    if path.name == f"{day.isoformat()}.db":
        return day.isoformat()
    return None


def quote_identifier(name):
    return '"' + name.replace('"', '""') + '"'


def source_tables(connection):
    version = connection.execute("PRAGMA daily.user_version").fetchone()[0]
    tables = {name for (name,) in connection.execute("""
        SELECT name FROM daily.sqlite_schema
        WHERE type = 'table' AND substr(name, 1, 7) != 'sqlite_' AND name != 'selftest'
    """)}
    for revision, expected in LAYOUTS.items():
        # The first versioned build used a provisional stamp of 1 for the FOIA layout.
        if tables == expected and (version in (0, revision) or (version, revision) == (1, 5)):
            return revision, tables
    raise ValueError(f"Unsupported daily schema (user_version={version}, tables={sorted(tables)})")


def import_snapshot(connection, columns, day, path):
    with path.open("rb") as source:
        digest = hashlib.file_digest(source, "sha256").hexdigest()

    connection.execute("ATTACH DATABASE ? AS daily", (path.as_uri() + "?mode=ro",))
    try:
        with connection:
            connection.execute("BEGIN IMMEDIATE")
            revision, tables = source_tables(connection)
            previous = connection.execute(
                "SELECT source_sha256, daily_schema_version FROM snapshots WHERE snapshot_date = ?", (day,)
            ).fetchone()
            if previous and previous[0] == digest:
                if previous[1] != revision:
                    connection.execute(
                        "UPDATE snapshots SET daily_schema_version = ? WHERE snapshot_date = ?", (revision, day)
                    )
                return False
            connection.execute("DELETE FROM snapshots WHERE snapshot_date = ?", (day,))
            connection.execute(
                "INSERT INTO snapshots (snapshot_date, daily_schema_version, source_sha256) VALUES (?, ?, ?)",
                (day, revision, digest),
            )
            for table in sorted(tables):
                expected = columns[table]
                if table == "forms" and revision != 1:
                    expected = expected - {"offices"}
                actual = {name for (name,) in connection.execute(
                    "SELECT name FROM pragma_table_xinfo(?, 'daily')", (table,)
                )}
                if actual != expected:
                    raise ValueError(f"Unexpected {table} columns; missing {sorted(expected - actual)}, "
                                     f"extra {sorted(actual - expected)}")
                names = ", ".join(map(quote_identifier, sorted(expected)))
                quoted_table = quote_identifier(table)
                connection.execute(f"""
                    INSERT INTO main.{quoted_table} (snapshot_date, {names})
                    SELECT ?, {names} FROM daily.{quoted_table}
                """, (day,))
    finally:
        connection.execute("DETACH DATABASE daily")
    return True


def archive_columns(connection):
    return {
        table: {name for (name,) in connection.execute(
            "SELECT name FROM pragma_table_xinfo(?, 'main') WHERE name != 'snapshot_date'", (table,)
        )}
        for table in set().union(*LAYOUTS.values())
    }


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--database", type=Path, default=Path(".private/uscis.db"))
    parser.add_argument("sources", type=Path, nargs="+", help="Dated .db files or directories of dated .db files")
    args = parser.parse_args()

    paths = {}
    for source in args.sources:
        candidates = source.glob("*.db") if source.is_dir() else (source,)
        for path in candidates:
            day = snapshot_date(path)
            if day is None:
                if path == source:
                    parser.error(f"Expected a YYYY-MM-DD.db snapshot: {path}")
                continue
            resolved = path.resolve()
            if day in paths and paths[day] != resolved:
                parser.error(f"Multiple input snapshots for {day}")
            paths[day] = resolved
    if not paths:
        parser.error("No dated daily snapshots found")

    database = args.database.resolve()
    if database in paths.values():
        parser.error("The unified database cannot be one of the input snapshots")
    database.parent.mkdir(mode=0o700, parents=True, exist_ok=True)
    imported = 0
    with closing(sqlite3.connect(database.as_uri(), uri=True)) as connection:
        connection.execute("PRAGMA foreign_keys = ON")
        connection.execute("PRAGMA trusted_schema = OFF")
        version = connection.execute("PRAGMA main.user_version").fetchone()[0]
        migrate(connection, UNIFIED_MIGRATIONS)
        if 0 < version < 4:
            connection.execute("VACUUM")
        columns = archive_columns(connection)
        for day, path in sorted(paths.items()):
            try:
                imported += import_snapshot(connection, columns, day, path)
            except (OSError, ValueError, sqlite3.Error) as error:
                parser.exit(1, f"Cannot import {path}: {error}\n")
    print(f"Imported {imported} snapshot(s); {len(paths) - imported} unchanged.")


if __name__ == "__main__":
    main()
