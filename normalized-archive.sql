CREATE TABLE IF NOT EXISTS snapshots (
    snapshot_date TEXT PRIMARY KEY,
    daily_schema_version INTEGER NOT NULL,
    source_sha256 TEXT NOT NULL
) WITHOUT ROWID;

CREATE TABLE IF NOT EXISTS forms_versions (
    version_id INTEGER PRIMARY KEY,
    name TEXT NOT NULL,
    description_en TEXT,
    description_es TEXT,
    offices JSON
);

CREATE INDEX IF NOT EXISTS forms_key_history ON forms_versions (name);

CREATE TABLE IF NOT EXISTS forms_presence (
    snapshot_date TEXT NOT NULL REFERENCES snapshots(snapshot_date) ON DELETE CASCADE,
    version_id INTEGER NOT NULL REFERENCES forms_versions(version_id),
    PRIMARY KEY (snapshot_date, version_id)
) WITHOUT ROWID;

CREATE INDEX IF NOT EXISTS forms_presence_by_version ON forms_presence (version_id);

CREATE VIEW IF NOT EXISTS forms AS
SELECT p.snapshot_date, v.name, v.description_en, v.description_es, v.offices
FROM forms_presence AS p JOIN forms_versions AS v USING (version_id);

CREATE TRIGGER IF NOT EXISTS insert_forms INSTEAD OF INSERT ON forms
BEGIN
    SELECT RAISE(ABORT, 'Duplicate forms key in snapshot')
    WHERE EXISTS (
        SELECT 1 FROM forms_versions AS v JOIN forms_presence AS p USING (version_id)
        WHERE p.snapshot_date = NEW.snapshot_date AND v.name IS NEW.name
    );
    INSERT INTO forms_versions (name, description_en, description_es, offices)
    SELECT NEW.name, NEW.description_en, NEW.description_es, NEW.offices
    WHERE NOT EXISTS (SELECT 1 FROM forms_versions AS v WHERE v.name IS NEW.name AND v.description_en IS NEW.description_en AND v.description_es IS NEW.description_es AND v.offices IS NEW.offices);
    INSERT INTO forms_presence (snapshot_date, version_id)
    SELECT NEW.snapshot_date, v.version_id FROM forms_versions AS v
    WHERE v.name IS NEW.name AND v.description_en IS NEW.description_en AND v.description_es IS NEW.description_es AND v.offices IS NEW.offices;
END;

CREATE TABLE IF NOT EXISTS form_types_versions (
    version_id INTEGER PRIMARY KEY,
    form_name TEXT NOT NULL,
    form_key TEXT NOT NULL,
    form_type TEXT,
    description_en TEXT,
    description_es TEXT,
    offices JSON
);

CREATE INDEX IF NOT EXISTS form_types_key_history ON form_types_versions (form_name, form_key);

CREATE TABLE IF NOT EXISTS form_types_presence (
    snapshot_date TEXT NOT NULL REFERENCES snapshots(snapshot_date) ON DELETE CASCADE,
    version_id INTEGER NOT NULL REFERENCES form_types_versions(version_id),
    PRIMARY KEY (snapshot_date, version_id)
) WITHOUT ROWID;

CREATE INDEX IF NOT EXISTS form_types_presence_by_version ON form_types_presence (version_id);

CREATE VIEW IF NOT EXISTS form_types AS
SELECT p.snapshot_date, v.form_name, v.form_key, v.form_type, v.description_en, v.description_es, v.offices
FROM form_types_presence AS p JOIN form_types_versions AS v USING (version_id);

CREATE TRIGGER IF NOT EXISTS insert_form_types INSTEAD OF INSERT ON form_types
BEGIN
    SELECT RAISE(ABORT, 'Duplicate form_types key in snapshot')
    WHERE EXISTS (
        SELECT 1 FROM form_types_versions AS v JOIN form_types_presence AS p USING (version_id)
        WHERE p.snapshot_date = NEW.snapshot_date AND v.form_name IS NEW.form_name AND v.form_key IS NEW.form_key
    );
    INSERT INTO form_types_versions (form_name, form_key, form_type, description_en, description_es, offices)
    SELECT NEW.form_name, NEW.form_key, NEW.form_type, NEW.description_en, NEW.description_es, NEW.offices
    WHERE NOT EXISTS (SELECT 1 FROM form_types_versions AS v WHERE v.form_name IS NEW.form_name AND v.form_key IS NEW.form_key AND v.form_type IS NEW.form_type AND v.description_en IS NEW.description_en AND v.description_es IS NEW.description_es AND v.offices IS NEW.offices);
    INSERT INTO form_types_presence (snapshot_date, version_id)
    SELECT NEW.snapshot_date, v.version_id FROM form_types_versions AS v
    WHERE v.form_name IS NEW.form_name AND v.form_key IS NEW.form_key AND v.form_type IS NEW.form_type AND v.description_en IS NEW.description_en AND v.description_es IS NEW.description_es AND v.offices IS NEW.offices;
END;

CREATE TABLE IF NOT EXISTS offices_versions (
    version_id INTEGER PRIMARY KEY,
    code TEXT NOT NULL,
    description TEXT
);

CREATE INDEX IF NOT EXISTS offices_key_history ON offices_versions (code);

CREATE TABLE IF NOT EXISTS offices_presence (
    snapshot_date TEXT NOT NULL REFERENCES snapshots(snapshot_date) ON DELETE CASCADE,
    version_id INTEGER NOT NULL REFERENCES offices_versions(version_id),
    PRIMARY KEY (snapshot_date, version_id)
) WITHOUT ROWID;

CREATE INDEX IF NOT EXISTS offices_presence_by_version ON offices_presence (version_id);

CREATE VIEW IF NOT EXISTS offices AS
SELECT p.snapshot_date, v.code, v.description
FROM offices_presence AS p JOIN offices_versions AS v USING (version_id);

CREATE TRIGGER IF NOT EXISTS insert_offices INSTEAD OF INSERT ON offices
BEGIN
    SELECT RAISE(ABORT, 'Duplicate offices key in snapshot')
    WHERE EXISTS (
        SELECT 1 FROM offices_versions AS v JOIN offices_presence AS p USING (version_id)
        WHERE p.snapshot_date = NEW.snapshot_date AND v.code IS NEW.code
    );
    INSERT INTO offices_versions (code, description)
    SELECT NEW.code, NEW.description
    WHERE NOT EXISTS (SELECT 1 FROM offices_versions AS v WHERE v.code IS NEW.code AND v.description IS NEW.description);
    INSERT INTO offices_presence (snapshot_date, version_id)
    SELECT NEW.snapshot_date, v.version_id FROM offices_versions AS v
    WHERE v.code IS NEW.code AND v.description IS NEW.description;
END;

CREATE TABLE IF NOT EXISTS foia_processing_time_versions (
    version_id INTEGER PRIMARY KEY,
    id INTEGER NOT NULL,
    metricTimestamp TEXT,
    metricName TEXT,
    metricValue INTEGER,
    trackId INTEGER,
    officeId INTEGER,
    officeCode TEXT
);

CREATE INDEX IF NOT EXISTS foia_processing_time_key_history ON foia_processing_time_versions (id);

CREATE TABLE IF NOT EXISTS foia_processing_time_presence (
    snapshot_date TEXT NOT NULL REFERENCES snapshots(snapshot_date) ON DELETE CASCADE,
    version_id INTEGER NOT NULL REFERENCES foia_processing_time_versions(version_id),
    PRIMARY KEY (snapshot_date, version_id)
) WITHOUT ROWID;

CREATE INDEX IF NOT EXISTS foia_processing_time_presence_by_version ON foia_processing_time_presence (version_id);

CREATE VIEW IF NOT EXISTS foia_processing_time AS
SELECT p.snapshot_date, v.id, v.metricTimestamp, v.metricName, v.metricValue, v.trackId, v.officeId, v.officeCode
FROM foia_processing_time_presence AS p JOIN foia_processing_time_versions AS v USING (version_id);

CREATE TRIGGER IF NOT EXISTS insert_foia_processing_time INSTEAD OF INSERT ON foia_processing_time
BEGIN
    SELECT RAISE(ABORT, 'Duplicate foia_processing_time key in snapshot')
    WHERE EXISTS (
        SELECT 1 FROM foia_processing_time_versions AS v JOIN foia_processing_time_presence AS p USING (version_id)
        WHERE p.snapshot_date = NEW.snapshot_date AND v.id IS NEW.id
    );
    INSERT INTO foia_processing_time_versions (id, metricTimestamp, metricName, metricValue, trackId, officeId, officeCode)
    SELECT NEW.id, NEW.metricTimestamp, NEW.metricName, NEW.metricValue, NEW.trackId, NEW.officeId, NEW.officeCode
    WHERE NOT EXISTS (SELECT 1 FROM foia_processing_time_versions AS v WHERE v.id IS NEW.id AND v.metricTimestamp IS NEW.metricTimestamp AND v.metricName IS NEW.metricName AND v.metricValue IS NEW.metricValue AND v.trackId IS NEW.trackId AND v.officeId IS NEW.officeId AND v.officeCode IS NEW.officeCode);
    INSERT INTO foia_processing_time_presence (snapshot_date, version_id)
    SELECT NEW.snapshot_date, v.version_id FROM foia_processing_time_versions AS v
    WHERE v.id IS NEW.id AND v.metricTimestamp IS NEW.metricTimestamp AND v.metricName IS NEW.metricName AND v.metricValue IS NEW.metricValue AND v.trackId IS NEW.trackId AND v.officeId IS NEW.officeId AND v.officeCode IS NEW.officeCode;
END;

CREATE TABLE IF NOT EXISTS processing_time_keys (
    key_id INTEGER PRIMARY KEY,
    form_name TEXT NOT NULL, office_code TEXT NOT NULL, form_subtype TEXT NOT NULL,
    UNIQUE (form_name, office_code, form_subtype)
);

CREATE INDEX IF NOT EXISTS processing_time_keys_by_office ON processing_time_keys (office_code);

CREATE TABLE IF NOT EXISTS processing_time_notes (
    note_id INTEGER PRIMARY KEY,
    form_note_en TEXT, form_note_es TEXT, subtype_info_en TEXT, subtype_info_es TEXT, subtype_note_en TEXT, subtype_note_es TEXT,
    fingerprint TEXT GENERATED ALWAYS AS (json_array(form_note_en, form_note_es, subtype_info_en, subtype_info_es, subtype_note_en, subtype_note_es)) VIRTUAL UNIQUE
);

CREATE TABLE IF NOT EXISTS processing_time_observations (
    snapshot_date TEXT NOT NULL REFERENCES snapshots(snapshot_date) ON DELETE CASCADE,
    key_id INTEGER NOT NULL REFERENCES processing_time_keys(key_id),
    note_id INTEGER NOT NULL REFERENCES processing_time_notes(note_id),
    publication_date TEXT, range_upper REAL, range_upper_unit TEXT, range_lower REAL, range_lower_unit TEXT, service_request_date TEXT,
    PRIMARY KEY (snapshot_date, key_id)
) WITHOUT ROWID;

CREATE INDEX IF NOT EXISTS processing_time_observations_by_key ON processing_time_observations (key_id);

CREATE VIEW IF NOT EXISTS processing_time AS
SELECT o.snapshot_date, k.form_name, k.office_code, n.form_note_en, n.form_note_es, k.form_subtype, o.publication_date, o.range_upper, o.range_upper_unit, o.range_lower, o.range_lower_unit, o.service_request_date, n.subtype_info_en, n.subtype_info_es, n.subtype_note_en, n.subtype_note_es
FROM processing_time_observations AS o
JOIN processing_time_keys AS k USING (key_id)
JOIN processing_time_notes AS n USING (note_id);

CREATE TRIGGER IF NOT EXISTS insert_processing_time INSTEAD OF INSERT ON processing_time
BEGIN
    INSERT INTO processing_time_keys (form_name, office_code, form_subtype)
    VALUES (NEW.form_name, NEW.office_code, NEW.form_subtype) ON CONFLICT (form_name, office_code, form_subtype) DO NOTHING;
    INSERT INTO processing_time_notes (form_note_en, form_note_es, subtype_info_en, subtype_info_es, subtype_note_en, subtype_note_es)
    VALUES (NEW.form_note_en, NEW.form_note_es, NEW.subtype_info_en, NEW.subtype_info_es, NEW.subtype_note_en, NEW.subtype_note_es) ON CONFLICT (fingerprint) DO NOTHING;
    INSERT INTO processing_time_observations (snapshot_date, key_id, note_id, publication_date, range_upper, range_upper_unit, range_lower, range_lower_unit, service_request_date)
    SELECT NEW.snapshot_date, k.key_id, n.note_id, NEW.publication_date, NEW.range_upper, NEW.range_upper_unit, NEW.range_lower, NEW.range_lower_unit, NEW.service_request_date
    FROM processing_time_keys AS k, processing_time_notes AS n
    WHERE k.form_name IS NEW.form_name AND k.office_code IS NEW.office_code AND k.form_subtype IS NEW.form_subtype
      AND n.fingerprint = json_array(NEW.form_note_en, NEW.form_note_es, NEW.subtype_info_en, NEW.subtype_info_es, NEW.subtype_note_en, NEW.subtype_note_es);
END;

CREATE VIEW IF NOT EXISTS daily_snapshot (snapshot_date, table_name, record) AS
SELECT snapshot_date, 'snapshots', json_object(
    'daily_schema_version', daily_schema_version, 'source_sha256', source_sha256)
FROM snapshots
UNION ALL
SELECT * FROM (
SELECT snapshot_date, 'forms', json_object(
    'name', name, 'description_en', description_en, 'description_es', description_es, 'offices', offices)
FROM forms
UNION ALL
SELECT snapshot_date, 'form_types', json_object(
    'form_name', form_name, 'form_key', form_key, 'form_type', form_type,
    'description_en', description_en, 'description_es', description_es, 'offices', offices)
FROM form_types
UNION ALL
SELECT snapshot_date, 'offices', json_object('code', code, 'description', description)
FROM offices
UNION ALL
SELECT snapshot_date, 'processing_time', json_object(
    'form_name', form_name, 'office_code', office_code, 'form_note_en', form_note_en,
    'form_note_es', form_note_es, 'form_subtype', form_subtype, 'publication_date', publication_date,
    'range_upper', range_upper, 'range_upper_unit', range_upper_unit,
    'range_lower', range_lower, 'range_lower_unit', range_lower_unit,
    'service_request_date', service_request_date, 'subtype_info_en', subtype_info_en,
    'subtype_info_es', subtype_info_es, 'subtype_note_en', subtype_note_en, 'subtype_note_es', subtype_note_es)
FROM processing_time
UNION ALL
SELECT snapshot_date, 'foia_processing_time', json_object(
    'id', id, 'metricTimestamp', metricTimestamp, 'metricName', metricName, 'metricValue', metricValue,
    'trackId', trackId, 'officeId', officeId, 'officeCode', officeCode)
FROM foia_processing_time
);
