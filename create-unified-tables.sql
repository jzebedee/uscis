CREATE TABLE snapshots (
    snapshot_date TEXT PRIMARY KEY,
    source_user_version INTEGER NOT NULL,
    source_sha256 TEXT NOT NULL
) WITHOUT ROWID;

CREATE TABLE forms (
    snapshot_date TEXT NOT NULL REFERENCES snapshots(snapshot_date) ON DELETE CASCADE,
    name TEXT NOT NULL,
    description_en TEXT,
    description_es TEXT,
    offices JSON,
    PRIMARY KEY (snapshot_date, name)
) WITHOUT ROWID;

CREATE TABLE form_types (
    snapshot_date TEXT NOT NULL REFERENCES snapshots(snapshot_date) ON DELETE CASCADE,
    form_name TEXT NOT NULL,
    form_key TEXT NOT NULL,
    form_type TEXT,
    description_en TEXT,
    description_es TEXT,
    offices JSON,
    PRIMARY KEY (snapshot_date, form_name, form_key)
) WITHOUT ROWID;

CREATE TABLE offices (
    snapshot_date TEXT NOT NULL REFERENCES snapshots(snapshot_date) ON DELETE CASCADE,
    code TEXT NOT NULL,
    description TEXT,
    PRIMARY KEY (snapshot_date, code)
) WITHOUT ROWID;

CREATE TABLE processing_time (
    snapshot_date TEXT NOT NULL REFERENCES snapshots(snapshot_date) ON DELETE CASCADE,
    form_name TEXT NOT NULL,
    office_code TEXT NOT NULL,
    form_note_en TEXT,
    form_note_es TEXT,
    form_subtype TEXT NOT NULL,
    publication_date TEXT,
    range_upper REAL,
    range_upper_unit TEXT,
    range_lower REAL,
    range_lower_unit TEXT,
    service_request_date TEXT,
    subtype_info_en TEXT,
    subtype_info_es TEXT,
    subtype_note_en TEXT,
    subtype_note_es TEXT,
    PRIMARY KEY (snapshot_date, form_name, office_code, form_subtype)
) WITHOUT ROWID;

CREATE TABLE foia_processing_time (
    snapshot_date TEXT NOT NULL REFERENCES snapshots(snapshot_date) ON DELETE CASCADE,
    id INTEGER NOT NULL,
    metricTimestamp TEXT,
    metricName TEXT,
    metricValue INTEGER,
    trackId INTEGER,
    officeId INTEGER,
    officeCode TEXT,
    PRIMARY KEY (snapshot_date, id)
) WITHOUT ROWID;
