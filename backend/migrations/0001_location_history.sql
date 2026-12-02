CREATE TABLE IF NOT EXISTS location_history (
    id INTEGER PRIMARY KEY AUTOINCREMENT,

    device_id TEXT NOT NULL,

    latitude REAL NOT NULL
        CHECK (latitude >= -90 AND latitude <= 90),

    longitude REAL NOT NULL
        CHECK (longitude >= -180 AND longitude <= 180),

    accuracy_m REAL,

    recorded_at TEXT NOT NULL,

    local_date TEXT NOT NULL,

    created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP
);

CREATE INDEX IF NOT EXISTS idx_location_history_device_date
ON location_history (device_id, local_date);

CREATE INDEX IF NOT EXISTS idx_location_history_recorded_at
ON location_history (device_id, recorded_at);
