CREATE TABLE IF NOT EXISTS notification_events (
    id TEXT PRIMARY KEY,

    device_id TEXT NOT NULL,

    app_name TEXT NOT NULL,

    notification_title TEXT,

    notification_content TEXT,

    posted_at TEXT NOT NULL,

    received_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP,

    FOREIGN KEY (device_id)
        REFERENCES devices(id)
        ON DELETE CASCADE
);

CREATE INDEX IF NOT EXISTS idx_notification_events_device
ON notification_events (device_id, posted_at);

CREATE INDEX IF NOT EXISTS idx_notification_events_received
ON notification_events (received_at);
