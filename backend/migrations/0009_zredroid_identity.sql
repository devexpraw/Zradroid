ALTER TABLE devices
ADD COLUMN zredroid_uid TEXT;

CREATE INDEX IF NOT EXISTS idx_devices_zredroid_uid
ON devices (zredroid_uid);
