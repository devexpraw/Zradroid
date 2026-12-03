ALTER TABLE devices
ADD COLUMN device_fingerprint_hash TEXT;

CREATE UNIQUE INDEX IF NOT EXISTS idx_devices_active_fingerprint
ON devices (owner_uid, device_fingerprint_hash)
WHERE disconnected_at IS NULL
  AND device_fingerprint_hash IS NOT NULL;
