CREATE TABLE IF NOT EXISTS feature_sessions (
    id TEXT PRIMARY KEY,

    device_id TEXT NOT NULL,

    feature_type TEXT NOT NULL
        CHECK (
            feature_type IN (
                'remote_camera',
                'sound_around',
                'live_screen'
            )
        ),

    status TEXT NOT NULL DEFAULT 'pending'
        CHECK (
            status IN (
                'pending',
                'active',
                'completed',
                'cancelled',
                'failed'
            )
        ),

    started_at TEXT,

    ended_at TEXT,

    created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP,

    FOREIGN KEY (device_id)
        REFERENCES devices(id)
        ON DELETE CASCADE
);

CREATE INDEX IF NOT EXISTS idx_feature_sessions_device
ON feature_sessions (device_id, created_at);

CREATE INDEX IF NOT EXISTS idx_feature_sessions_status
ON feature_sessions (status);
