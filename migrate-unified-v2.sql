ALTER TABLE snapshots RENAME COLUMN source_user_version TO daily_schema_version;

-- Version 1 in the old catalog was the provisional stamp on the FOIA layout.
-- Use stored rows or the public release dates when an optional table was empty.
UPDATE snapshots
SET daily_schema_version = CASE
    WHEN daily_schema_version = 1 OR snapshot_date >= '2025-02-24'
        OR EXISTS (SELECT 1 FROM foia_processing_time WHERE snapshot_date = snapshots.snapshot_date) THEN 5
    WHEN snapshot_date >= '2022-05-05'
        OR EXISTS (SELECT 1 FROM form_types WHERE snapshot_date = snapshots.snapshot_date) THEN 2
    ELSE 1
END;
