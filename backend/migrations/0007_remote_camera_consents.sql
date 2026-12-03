CREATE TABLE IF NOT EXISTS remote_camera_consents (
    device_id TEXT PRIMARY KEY,

    enabled INTEGER NOT NULL DEFAULT 0
        CHECK (enabled IN (0, 1)),

    updated_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP,

    FOREIGN KEY (device_id)
        REFERENCES devices(id)
        ON DELETE CASCADE
);

CREATE INDEX IF NOT EXISTS idx_remote_camera_consents_enabled
ON remote_camera_consents (enabled);
