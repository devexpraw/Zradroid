CREATE TABLE IF NOT EXISTS pairing_codes (
    id TEXT PRIMARY KEY,

    owner_uid TEXT NOT NULL,

    code_hash TEXT NOT NULL UNIQUE,

    created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP,

    revoked_at TEXT,

    failed_attempts INTEGER NOT NULL DEFAULT 0,

    last_attempt_at TEXT
);

CREATE INDEX IF NOT EXISTS idx_pairing_codes_owner
ON pairing_codes (owner_uid);

CREATE INDEX IF NOT EXISTS idx_pairing_codes_active
ON pairing_codes (owner_uid, revoked_at);
