PRAGMA foreign_keys=ON;
CREATE TABLE IF NOT EXISTS exchange_meta(key TEXT PRIMARY KEY,value TEXT NOT NULL);
CREATE TABLE IF NOT EXISTS exchange_plant(plant_id TEXT PRIMARY KEY,registry_json TEXT NOT NULL);
CREATE TABLE IF NOT EXISTS exchange_record(record_key TEXT PRIMARY KEY,plant_id TEXT NOT NULL REFERENCES exchange_plant,revision TEXT NOT NULL,source_path TEXT NOT NULL);
CREATE TABLE IF NOT EXISTS exchange_name(plant_id TEXT NOT NULL REFERENCES exchange_plant,label TEXT NOT NULL,PRIMARY KEY(plant_id,label));
CREATE TABLE IF NOT EXISTS submission(
 submission_id TEXT PRIMARY KEY,principal_id TEXT NOT NULL,contributor_type TEXT NOT NULL,participation_type TEXT NOT NULL,
 operation_key TEXT NOT NULL,request_hash TEXT NOT NULL,fingerprint TEXT NOT NULL,
 raw_json TEXT NOT NULL,normalized_json TEXT NOT NULL,created_at TEXT NOT NULL,created_seconds REAL NOT NULL,
 status TEXT NOT NULL CHECK(status IN ('queued','published','rejected','duplicate')),
 reasons_json TEXT NOT NULL,duplicate_of TEXT REFERENCES submission,
 UNIQUE(principal_id,operation_key)
);
CREATE INDEX IF NOT EXISTS submission_fingerprint ON submission(fingerprint);
CREATE TABLE IF NOT EXISTS field_assertion(
 assertion_id TEXT PRIMARY KEY,plant_id TEXT NOT NULL REFERENCES exchange_plant,record_key TEXT REFERENCES exchange_record,
 field TEXT NOT NULL,value_json TEXT NOT NULL,units TEXT,context_json TEXT NOT NULL,references_json TEXT NOT NULL,
 contributor_id TEXT,contributor_type TEXT,participation_type TEXT,submitted_at TEXT,verified_at TEXT,
 classification TEXT NOT NULL CHECK(classification IN ('scientifically_verified','expert_reviewed','practitioner_guidance','community_observed','ai_estimated','simulation_derived','disputed','unknown')),
 review_status TEXT NOT NULL,reviewer_id TEXT,submission_id TEXT REFERENCES submission,
 version INTEGER NOT NULL,previous_json TEXT NOT NULL,source_json TEXT NOT NULL,
 evidence_status TEXT NOT NULL
);
CREATE INDEX IF NOT EXISTS field_subject ON field_assertion(plant_id,field);
CREATE TABLE IF NOT EXISTS review_event(
 event_id TEXT PRIMARY KEY,submission_id TEXT NOT NULL REFERENCES submission,reviewer_id TEXT NOT NULL,
 decision TEXT NOT NULL,reason TEXT NOT NULL,classification TEXT,at TEXT NOT NULL,version INTEGER NOT NULL
);
CREATE TRIGGER IF NOT EXISTS assertions_append_only_update BEFORE UPDATE ON field_assertion BEGIN SELECT RAISE(ABORT,'Assertions are append only'); END;
CREATE TRIGGER IF NOT EXISTS assertions_append_only_delete BEFORE DELETE ON field_assertion BEGIN SELECT RAISE(ABORT,'Assertions are append only'); END;
CREATE TRIGGER IF NOT EXISTS review_append_only_update BEFORE UPDATE ON review_event BEGIN SELECT RAISE(ABORT,'Reviews are append only'); END;
CREATE TRIGGER IF NOT EXISTS review_append_only_delete BEFORE DELETE ON review_event BEGIN SELECT RAISE(ABORT,'Reviews are append only'); END;
CREATE TRIGGER IF NOT EXISTS submission_original_immutable BEFORE UPDATE OF raw_json,normalized_json,principal_id,contributor_type,participation_type,operation_key,request_hash,fingerprint,created_at,created_seconds ON submission BEGIN SELECT RAISE(ABORT,'Original submission is immutable'); END;
CREATE TRIGGER IF NOT EXISTS submission_no_delete BEFORE DELETE ON submission BEGIN SELECT RAISE(ABORT,'Submissions are retained'); END;
