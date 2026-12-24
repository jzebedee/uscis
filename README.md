# USCIS Dataset [![GitHub Sponsors](https://img.shields.io/github/sponsors/jzebedee)](https://github.com/sponsors/jzebedee)

[![Build USCIS DB](https://github.com/jzebedee/uscis/actions/workflows/build_db.yml/badge.svg)](https://github.com/jzebedee/uscis/actions/workflows/build_db.yml)

Daily datasets of USCIS form processing times

## About

The U.S. Citizenship and Immigration Services (USCIS) provides estimated [case processing times](https://egov.uscis.gov/processing-times/more-info) and [information request processing times](https://first.uscis.gov/#/check-status) that vary by form and service center. These estimates include both an estimate of the case adjudication time as well as the _case inquiry date_, which determines when an applicant may contact USCIS regarding a case that is outside of normal processing times.

Unfortunately, these estimates are updated silently without any notification or record, sometimes multiple times per day. This project is an attempt to provide transparency for applicants who may be surprised to find that their case inquiry date was changed without their knowledge.

## How it works

The dataset releases are produced on a daily cron schedule that scrapes the USCIS case processing time site and compiles the results into a SQLite database.

Download all database releases into `dbs/` with [uv](https://docs.astral.sh/uv/):

```sh
uv run --group download python download_databases.py
```

The raw JSON results are also collected into a [SQLite archive](https://www.sqlite.org/sqlar.html) and published as an artifact, in the case of debugging or if there's additional information to extract. These artifacts are _not_ a permanent collection and will be removed eventually based on the [artifact retention period](https://docs.github.com/en/organizations/managing-organization-settings/configuring-the-retention-period-for-github-actions-artifacts-and-logs-in-your-organization).

## Private unified database

```sh
python3 ingest_snapshots.py dbs/
```

This imports `YYYY-MM-DD.db` files into the ignored `.private/uscis.db`, without modifying the inputs. `snapshots` records the date, effective `daily_schema_version`, and file fingerprint. Rerunning skips identical submissions and atomically replaces a date if its snapshot changed. `selftest` is a daily-file checksum table, not part of the unified dataset.

The archive stores repeated records once and links them to their snapshot dates. Processing-time measurements keep their daily values but share form/office keys and multilingual notes across days. The original dataset names are SQL views with the same columns.

Daily and unified databases have independent migration sequences in `database_schema.py`, tracked by each file's `PRAGMA main.user_version`. New daily builds are stamped `5`. Historical release assets were stamped on `2026-12-23` without changing their data. Older downloads may still report `0`; the importer recognizes their revision without rewriting the files:

| Dataset releases | Daily schema revision | Change |
| --- | ---: | --- |
| v0.1 | 1 | Offices stored on `forms` |
| v0.2–v0.4 | 2 | Offices grouped in `form_types`; v0.3 and v0.4 made no schema changes |
| v0.5 | 5 | Added `foia_processing_time` |

Query a single day across all dataset tables with the `daily_snapshot` view:

```sql
SELECT table_name, record
FROM daily_snapshot
WHERE snapshot_date = '2025-02-24';
```

Each `record` is a JSON object containing one row from `table_name`. The `snapshots` row carries the schema revision and file fingerprint. A missing date returns no rows. For history across dates, query the source table by its daily primary key; for processing times, lookups by office code are also indexed.

### Archive service endpoints

Configure repository variable `ARCHIVE_URL` with the archive service's HTTPS base URL and secret `ARCHIVE_API_TOKEN` with its bearer token.

| Endpoint | Purpose |
| --- | --- |
| `POST /webhook` | Receives signed GitHub release notifications. Register it for release events using the service's webhook secret. |
| `GET /gaps?from=YYYY-MM-DD&to=YYYY-MM-DD` | Returns `{"gaps":["YYYY-MM-DD",...]}` for an inclusive date range. |
| `POST /db?date=YYYY-MM-DD` | Submits raw daily `.db` bytes and returns `{"imported":true}` for a new or changed snapshot, or `{"imported":false}` for an identical one. |

`/gaps` and `/db` use `Authorization: Bearer <ARCHIVE_API_TOKEN>`. The daily workflow publishes only after attaching the snapshot; publication does not wait for ingestion. The reconciliation workflow checks the last 14 UTC dates and submits missing snapshots with a matching published release.

To backfill from downloaded snapshots, set the same `ARCHIVE_URL` and `ARCHIVE_API_TOKEN` in your shell:

```sh
python3 backfill_archive.py dbs/
```

Backfill is resumable: it transfers only missing dated snapshots. The local unified file is not uploaded, and no endpoint returns the unified database or its records.

## Changelog

### v0.5 - 2025-02-23

* We now collect FOIA processing times.

#### Schema

##### `forms` table
```sql
CREATE TABLE forms(
    name TEXT PRIMARY KEY,
    description_en TEXT,
    description_es TEXT
) WITHOUT ROWID
```

##### `offices` table
```sql
CREATE TABLE offices(
  "code" TEXT PRIMARY KEY,
  "description" TEXT
) WITHOUT ROWID
```

##### `foia_processing_time` table
```sql
CREATE TABLE "foia_processing_time" (
  "id"	INTEGER,
  "metricTimestamp"	TEXT,
  "metricName"	TEXT,
  "metricValue"	INTEGER,
  "trackId"	INTEGER,
  "officeId"	INTEGER,
  "officeCode"	TEXT,
  PRIMARY KEY("id")
) WITHOUT ROWID
```

##### `processing_time` table
```sql
CREATE TABLE processing_time(
  "form_name" TEXT,
  "office_code" TEXT,
  "form_note_en" TEXT,
  "form_note_es" TEXT,
  "form_subtype" TEXT,
  "publication_date" TEXT,
  "range_upper" REAL,
  "range_upper_unit" TEXT,
  "range_lower" REAL,
  "range_lower_unit" TEXT,
  "service_request_date" TEXT,
  "subtype_info_en" TEXT,
  "subtype_info_es" TEXT,
  "subtype_note_en" TEXT,
  "subtype_note_es" TEXT,
  PRIMARY KEY("form_name","office_code","form_subtype")
) WITHOUT ROWID
```

##### `form_types` table
```sql
CREATE TABLE form_types(
    form_name TEXT,
    form_key TEXT,
    form_type TEXT,
    description_en TEXT,
    description_es TEXT,
    offices JSON,
    PRIMARY KEY("form_name","form_key")
) WITHOUT ROWID
```

##### `selftest` table
Used for [SQLite database integrity self-tests](https://www.sqlite.org/cli.html#database_content_self_tests)

### v0.4 - 2025-02-03

* USCIS has begun aggressively blocking scraping requests and significantly limited who can reach their website. Collecting form processing times now requires us to go through a much more time and resource intensive process using residential proxy servers. I've added a link to my [funding page](https://github.com/sponsors/jzebedee) if you'd like to support the project.

### v0.3 - 2023-07-29

* Release notes are now generated with `sqldiff` output to compare daily changes

### v0.2 - 2022-05-05

* Office data is now grouped by form subtype in the `form_types` table
* JSON result artifacts are now published in each action run

#### Schema

##### `forms` table
```sql
CREATE TABLE forms(
    name TEXT PRIMARY KEY,
    description_en TEXT,
    description_es TEXT
) WITHOUT ROWID
```

##### `offices` table
```sql
CREATE TABLE offices(
    code TEXT PRIMARY KEY,
    description TEXT
) WITHOUT ROWID
```

##### `processing_time` table
```sql
CREATE TABLE processing_time(
  "form_name" TEXT,
  "office_code" TEXT,
  "form_note_en" TEXT,
  "form_note_es" TEXT,
  "form_subtype" TEXT,
  "publication_date" TEXT,
  "range_upper" REAL,
  "range_upper_unit" TEXT,
  "range_lower" REAL,
  "range_lower_unit" TEXT,
  "service_request_date" TEXT,
  "subtype_info_en" TEXT,
  "subtype_info_es" TEXT,
  "subtype_note_en" TEXT,
  "subtype_note_es" TEXT,
  PRIMARY KEY("form_name","office_code","form_subtype")
) WITHOUT ROWID
```

##### `form_types` table
```sql
CREATE TABLE form_types(
    form_name TEXT,
    form_key TEXT,
    form_type TEXT,
    description_en TEXT,
    description_es TEXT,
    offices JSON,
    PRIMARY KEY("form_name","form_key")
) WITHOUT ROWID
```

##### `selftest` table
Used for [SQLite database integrity self-tests](https://www.sqlite.org/cli.html#database_content_self_tests)

### v0.1 - 2022-03-21

* Initial release

#### Schema

##### `forms` table
```sql
CREATE TABLE forms(
    name TEXT PRIMARY KEY,
    description_en TEXT,
    description_es TEXT,
    offices JSON
) WITHOUT ROWID
```

##### `offices` table
```sql
CREATE TABLE offices(
    code TEXT PRIMARY KEY,
    description TEXT
) WITHOUT ROWID
```

##### `processing_time` table
```sql
CREATE TABLE processing_time(
  "form_name" TEXT,
  "office_code" TEXT,
  "form_note_en" TEXT,
  "form_note_es" TEXT,
  "form_subtype" TEXT,
  "publication_date" TEXT,
  "range_upper" REAL,
  "range_upper_unit" TEXT,
  "range_lower" REAL,
  "range_lower_unit" TEXT,
  "service_request_date" TEXT,
  "subtype_info_en" TEXT,
  "subtype_info_es" TEXT,
  "subtype_note_en" TEXT,
  "subtype_note_es" TEXT,
  PRIMARY KEY("form_name","office_code","form_subtype")
) WITHOUT ROWID
```

##### `selftest` table
Used for [SQLite database integrity self-tests](https://www.sqlite.org/cli.html#database_content_self_tests)
