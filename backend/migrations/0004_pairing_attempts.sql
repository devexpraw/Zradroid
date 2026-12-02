CREATE TABLE IF NOT EXISTS pairing_attempts (
    id INTEGER PRIMARY KEY AUTOINCREMENT,

    device_fingerprint_hash TEXT NOT NULL,

    pairing_code_id TEXT,

    attempted_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP,

    success INTEGER NOT NULL DEFAULT 0
        CHECK (success IN (0, 1)),

    FOREIGN KEY (pairing_code_id)
        REFERENCES pairing_codes(id)
        ON DELETE SET NULL
);

CREATE INDEX IF NOT EXISTS idx_pairing_attempts_device_time
ON pairing_attempts (
    device_fingerprint_hash,
    attempted_at
);

CREATE INDEX IF NOT EXISTS idx_pairing_attempts_code
ON pairing_attempts (pairing_code_id);
