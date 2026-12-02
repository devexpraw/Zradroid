CREATE TABLE IF NOT EXISTS text_activity (
    id TEXT PRIMARY KEY,

    device_id TEXT NOT NULL,

    source_app TEXT NOT NULL,

    text_content TEXT NOT NULL,

    recorded_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP,

    FOREIGN KEY (device_id)
        REFERENCES devices(id)
        ON DELETE CASCADE
);

CREATE INDEX IF NOT EXISTS idx_text_activity_device
ON text_activity (device_id, recorded_at);
