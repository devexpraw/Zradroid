CREATE TABLE IF NOT EXISTS devices (
    id TEXT PRIMARY KEY,

    owner_uid TEXT NOT NULL,

    device_name TEXT NOT NULL,

    platform TEXT NOT NULL DEFAULT 'android',

    device_token_hash TEXT NOT NULL,

    created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP,

    last_seen_at TEXT,

    disconnected_at TEXT
);

CREATE INDEX IF NOT EXISTS idx_devices_owner
ON devices (owner_uid);

CREATE INDEX IF NOT EXISTS idx_devices_status
ON devices (owner_uid, disconnected_at);
