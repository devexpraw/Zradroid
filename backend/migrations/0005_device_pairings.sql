CREATE TABLE IF NOT EXISTS device_pairings (
    id TEXT PRIMARY KEY,

    device_id TEXT NOT NULL,

    pairing_code_id TEXT,

    paired_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP,

    disconnected_at TEXT,

    FOREIGN KEY (device_id)
        REFERENCES devices(id)
        ON DELETE CASCADE,

    FOREIGN KEY (pairing_code_id)
        REFERENCES pairing_codes(id)
        ON DELETE SET NULL
);

CREATE INDEX IF NOT EXISTS idx_device_pairings_device
ON device_pairings (device_id);

CREATE INDEX IF NOT EXISTS idx_device_pairings_active
ON device_pairings (device_id, disconnected_at);

CREATE INDEX IF NOT EXISTS idx_device_pairings_code
ON device_pairings (pairing_code_id);
