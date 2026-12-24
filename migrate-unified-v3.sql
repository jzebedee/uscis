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

CREATE INDEX IF NOT EXISTS forms_history ON forms (name, snapshot_date);
CREATE INDEX IF NOT EXISTS form_types_history ON form_types (form_name, form_key, snapshot_date);
CREATE INDEX IF NOT EXISTS offices_history ON offices (code, snapshot_date);
CREATE INDEX IF NOT EXISTS processing_time_history ON processing_time (form_name, office_code, form_subtype, snapshot_date);
CREATE INDEX IF NOT EXISTS processing_time_office_history ON processing_time (office_code, snapshot_date);
CREATE INDEX IF NOT EXISTS foia_processing_time_history ON foia_processing_time (id, snapshot_date);
