"""Versioned migrations for newly built daily snapshots and the unified database."""

import argparse
from contextlib import closing
from pathlib import Path
import sqlite3


SQL_DIR = Path(__file__).resolve().parent
# Daily snapshots are built from scratch; legacy layouts are read by the importer.
DAILY_MIGRATIONS = (
    (5, (
        "create-forms-table.sql",
        "create-offices-table.sql",
        "create-form-types-table.sql",
        "create-processing-time-table.sql",
        "create-foia-processing-time-table.sql",
    )),
)
UNIFIED_MIGRATIONS = ((4, ("normalized-archive.sql",)),)


def migrate(connection, migrations):
    version = connection.execute("PRAGMA main.user_version").fetchone()[0]
    if version != 0 and version not in {revision for revision, _ in migrations}:
        raise ValueError(f"Unsupported schema user_version: {version}")
    if version == 0 and connection.execute("SELECT 1 FROM main.sqlite_schema LIMIT 1").fetchone():
        raise ValueError("Refusing to initialize a nonempty, unversioned database")

    for next_version, files in migrations:
        if next_version <= version:
            continue
        ddl = "\n".join((SQL_DIR / filename).read_text(encoding="utf-8") for filename in files)
        with connection:
            connection.executescript(f"BEGIN IMMEDIATE;\n{ddl}\nPRAGMA main.user_version = {next_version};\nCOMMIT;")


def main():
    parser = argparse.ArgumentParser(description="Initialize or migrate a daily build database.")
    parser.add_argument("database", type=Path)
    args = parser.parse_args()
    with closing(sqlite3.connect(args.database)) as connection:
        migrate(connection, DAILY_MIGRATIONS)


if __name__ == "__main__":
    main()
