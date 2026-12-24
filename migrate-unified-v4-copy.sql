INSERT INTO forms (snapshot_date, name, description_en, description_es, offices)
SELECT snapshot_date, name, description_en, description_es, offices FROM old_forms;
DROP TABLE old_forms;

INSERT INTO form_types (snapshot_date, form_name, form_key, form_type, description_en, description_es, offices)
SELECT snapshot_date, form_name, form_key, form_type, description_en, description_es, offices FROM old_form_types;
DROP TABLE old_form_types;

INSERT INTO offices (snapshot_date, code, description)
SELECT snapshot_date, code, description FROM old_offices;
DROP TABLE old_offices;

INSERT INTO processing_time_keys (form_name, office_code, form_subtype)
SELECT DISTINCT form_name, office_code, form_subtype FROM old_processing_time;
INSERT INTO processing_time_notes (form_note_en, form_note_es, subtype_info_en, subtype_info_es, subtype_note_en, subtype_note_es)
SELECT DISTINCT form_note_en, form_note_es, subtype_info_en, subtype_info_es, subtype_note_en, subtype_note_es
FROM old_processing_time;
INSERT INTO processing_time_observations (
    snapshot_date, key_id, note_id, publication_date, range_upper, range_upper_unit,
    range_lower, range_lower_unit, service_request_date
)
SELECT o.snapshot_date, k.key_id, n.note_id, o.publication_date, o.range_upper, o.range_upper_unit,
       o.range_lower, o.range_lower_unit, o.service_request_date
FROM old_processing_time AS o
JOIN processing_time_keys AS k USING (form_name, office_code, form_subtype)
JOIN processing_time_notes AS n ON n.fingerprint = json_array(
    o.form_note_en, o.form_note_es, o.subtype_info_en, o.subtype_info_es, o.subtype_note_en, o.subtype_note_es
);
DROP TABLE old_processing_time;

INSERT INTO foia_processing_time (snapshot_date, id, metricTimestamp, metricName, metricValue, trackId, officeId, officeCode)
SELECT snapshot_date, id, metricTimestamp, metricName, metricValue, trackId, officeId, officeCode FROM old_foia_processing_time;
DROP TABLE old_foia_processing_time;
