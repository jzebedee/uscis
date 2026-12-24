DROP VIEW IF EXISTS daily_snapshot;
ALTER TABLE forms RENAME TO old_forms;
ALTER TABLE form_types RENAME TO old_form_types;
ALTER TABLE offices RENAME TO old_offices;
ALTER TABLE processing_time RENAME TO old_processing_time;
ALTER TABLE foia_processing_time RENAME TO old_foia_processing_time;
