
import {
    hashPairingCode,
    isValidPairingCode
} from "./pairing_code.js";

import {
    MAX_ZREDROID_DEVICES
} from "./pairing_service.js";

const MAX_ATTEMPTS = 10;
const RATE_WINDOW_MINUTES = 15;

async function sha256(value) {
    const data = new TextEncoder().encode(value);
    const digest = await crypto.subtle.digest("SHA-256", data);

    return Array.from(new Uint8Array(digest))
        .map(byte => byte.toString(16).padStart(2, "0"))
        .join("");
}

async function hashFingerprint(fingerprint, secret) {
    const key = await crypto.subtle.importKey(
        "raw",
        new TextEncoder().encode(secret),
        {
            name: "HMAC",
            hash: "SHA-256"
        },
        false,
        ["sign"]
    );

    const signature = await crypto.subtle.sign(
        "HMAC",
        key,
        new TextEncoder().encode(
            `zradroid:fingerprint:v1:${fingerprint}`
        )
    );

    return Array.from(new Uint8Array(signature))
        .map(byte => byte.toString(16).padStart(2, "0"))
        .join("");
}

function generateDeviceToken() {
    const bytes = new Uint8Array(32);
    crypto.getRandomValues(bytes);

    return Array.from(bytes)
        .map(byte => byte.toString(16).padStart(2, "0"))
        .join("");
}

async function recordPairingAttempt(
    env,
    fingerprintHash,
    pairingCodeId,
    success
) {
    await env.DB
        .prepare(
            `INSERT INTO pairing_attempts (
                device_fingerprint_hash,
                pairing_code_id,
                success
            ) VALUES (?, ?, ?)`
        )
        .bind(
            fingerprintHash,
            pairingCodeId,
            success ? 1 : 0
        )
        .run();
}

function connectionSuccess(
    device,
    deviceToken,
    deviceName,
    reused
) {
    return {
        success: true,
        message: reused
            ? "Existing Zredroid device reconnected successfully."
            : "Zredroid connected successfully.",
        deviceId: device.id,
        deviceToken,
        deviceName,
        reused,
        maxDevices: MAX_ZREDROID_DEVICES
    };
}

async function reconnectExistingDevice(
    env,
    device,
    pairingCode,
    zredroidUid,
    deviceName,
    platform,
    fingerprintHash
) {
    const deviceToken = generateDeviceToken();
    const deviceTokenHash = await sha256(deviceToken);

    const update = await env.DB
        .prepare(
            `UPDATE devices
             SET zredroid_uid = ?,
                 device_name = ?,
                 platform = ?,
                 device_token_hash = ?,
                 device_fingerprint_hash = ?,
                 last_seen_at = CURRENT_TIMESTAMP
             WHERE id = ?
               AND owner_uid = ?
               AND disconnected_at IS NULL
               AND EXISTS (
                   SELECT 1
                   FROM pairing_codes
                   WHERE id = ?
                     AND revoked_at IS NULL
               )`
        )
        .bind(
            zredroidUid,
            deviceName,
            platform,
            deviceTokenHash,
            fingerprintHash,
            device.id,
            pairingCode.owner_uid,
            pairingCode.id
        )
        .run();

    if (Number(update?.meta?.changes ?? 0) !== 1) {
        return {
            success: false,
            status: 409,
            error: "The device connection changed. Please try pairing again."
        };
    }

    await env.DB.batch([
        env.DB
            .prepare(
                `INSERT INTO device_pairings (
                    id,
                    device_id,
                    pairing_code_id
                )
                SELECT ?, ?, ?
                WHERE EXISTS (
                    SELECT 1
                    FROM devices
                    WHERE id = ?
                      AND disconnected_at IS NULL
                )
                AND EXISTS (
                    SELECT 1
                    FROM pairing_codes
                    WHERE id = ?
                      AND revoked_at IS NULL
                )`
            )
            .bind(
                crypto.randomUUID(),
                device.id,
                pairingCode.id,
                device.id,
                pairingCode.id
            ),

        env.DB
            .prepare(
                `INSERT INTO pairing_attempts (
                    device_fingerprint_hash,
                    pairing_code_id,
                    success
                ) VALUES (?, ?, 1)`
            )
            .bind(
                fingerprintHash,
                pairingCode.id
            )
    ]);

    return connectionSuccess(
        device,
        deviceToken,
        deviceName,
        true
    );
}

export async function connectZredroid(
    env,
    zredroidUid,
    input
) {
    const {
        code,
        deviceName,
        platform = "android",
        fingerprint
    } = input ?? {};

    if (
        typeof zredroidUid !== "string" ||
        zredroidUid.trim().length === 0
    ) {
        return {
            success: false,
            status: 401,
            error: "Valid Zredroid login is required."
        };
    }

    const secret = env.PAIRING_CODE_SECRET;

    if (
        typeof secret !== "string" ||
        secret.length < 32
    ) {
        throw new Error("Pairing service is not configured.");
    }

    if (!isValidPairingCode(code)) {
        return {
            success: false,
            status: 400,
            error: "Invalid pairing code."
        };
    }

    if (
        typeof deviceName !== "string" ||
        deviceName.trim().length === 0 ||
        deviceName.length > 100
    ) {
        return {
            success: false,
            status: 400,
            error: "Invalid device name."
        };
    }

    if (
        typeof fingerprint !== "string" ||
        fingerprint.length < 16 ||
        fingerprint.length > 200
    ) {
        return {
            success: false,
            status: 400,
            error: "Invalid device fingerprint."
        };
    }

    if (
        typeof platform !== "string" ||
        platform.length > 30
    ) {
        return {
            success: false,
            status: 400,
            error: "Invalid platform."
        };
    }

    const normalizedName = deviceName.trim();
    const normalizedPlatform = platform.trim();

    const fingerprintHash = await hashFingerprint(
        fingerprint,
        secret
    );

    const attempts = await env.DB
        .prepare(
            `SELECT COUNT(*) AS total
             FROM pairing_attempts
             WHERE device_fingerprint_hash = ?
               AND attempted_at >= datetime(
                   'now',
                   '-${RATE_WINDOW_MINUTES} minutes'
               )`
        )
        .bind(fingerprintHash)
        .first();

    if (Number(attempts?.total ?? 0) >= MAX_ATTEMPTS) {
        return {
            success: false,
            status: 429,
            error: "Too many pairing attempts. Try again later."
        };
    }

    const codeHash = await hashPairingCode(
        code,
        secret
    );

    const pairingCode = await env.DB
        .prepare(
            `SELECT id, owner_uid
             FROM pairing_codes
             WHERE code_hash = ?
               AND revoked_at IS NULL
             LIMIT 1`
        )
        .bind(codeHash)
        .first();

    if (!pairingCode) {
        await recordPairingAttempt(
            env,
            fingerprintHash,
            null,
            false
        );

        return {
            success: false,
            status: 401,
            error: "Invalid or inactive pairing code."
        };
    }

    const existingDevice = await env.DB
        .prepare(
            `SELECT id
             FROM devices
             WHERE owner_uid = ?
               AND device_fingerprint_hash = ?
               AND disconnected_at IS NULL
             LIMIT 1`
        )
        .bind(
            pairingCode.owner_uid,
            fingerprintHash
        )
        .first();

    if (existingDevice) {
        return reconnectExistingDevice(
            env,
            existingDevice,
            pairingCode,
            zredroidUid,
            normalizedName,
            normalizedPlatform,
            fingerprintHash
        );
    }

    const deviceId = crypto.randomUUID();
    const deviceToken = generateDeviceToken();
    const deviceTokenHash = await sha256(deviceToken);

    try {
        const results = await env.DB.batch([
            env.DB
                .prepare(
                    `INSERT INTO devices (
                        id,
                        owner_uid,
                        zredroid_uid,
                        device_name,
                        platform,
                        device_token_hash,
                        device_fingerprint_hash
                    )
                    SELECT ?, ?, ?, ?, ?, ?, ?
                    WHERE EXISTS (
                        SELECT 1
                        FROM pairing_codes
                        WHERE id = ?
                          AND revoked_at IS NULL
                    )
                    AND (
                        SELECT COUNT(*)
                        FROM devices
                        WHERE owner_uid = ?
                          AND disconnected_at IS NULL
                    ) < ?`
                )
                .bind(
                    deviceId,
                    pairingCode.owner_uid,
                    zredroidUid,
                    normalizedName,
                    normalizedPlatform,
                    deviceTokenHash,
                    fingerprintHash,
                    pairingCode.id,
                    pairingCode.owner_uid,
                    MAX_ZREDROID_DEVICES
                ),

            env.DB
                .prepare(
                    `INSERT INTO device_pairings (
                        id,
                        device_id,
                        pairing_code_id
                    )
                    SELECT ?, ?, ?
                    WHERE EXISTS (
                        SELECT 1
                        FROM devices
                        WHERE id = ?
                          AND disconnected_at IS NULL
                    )
                    AND EXISTS (
                        SELECT 1
                        FROM pairing_codes
                        WHERE id = ?
                          AND revoked_at IS NULL
                    )`
                )
                .bind(
                    crypto.randomUUID(),
                    deviceId,
                    pairingCode.id,
                    deviceId,
                    pairingCode.id
                ),

            env.DB
                .prepare(
                    `INSERT INTO pairing_attempts (
                        device_fingerprint_hash,
                        pairing_code_id,
                        success
                    )
                    VALUES (
                        ?,
                        ?,
                        CASE WHEN EXISTS (
                            SELECT 1
                            FROM devices
                            WHERE id = ?
                              AND disconnected_at IS NULL
                        ) THEN 1 ELSE 0 END
                    )`
                )
                .bind(
                    fingerprintHash,
                    pairingCode.id,
                    deviceId
                )
        ]);

        const inserted = Number(
            results?.[0]?.meta?.changes ?? 0
        );

        if (inserted !== 1) {
            return {
                success: false,
                status: 409,
                error: "Pairing code is inactive or the Zradroid account has reached its 4-device limit."
            };
        }

        return connectionSuccess(
            { id: deviceId },
            deviceToken,
            normalizedName,
            false
        );

    } catch (error) {
        // Another request may have connected this fingerprint
        // between the initial lookup and the insert.
        const racedDevice = await env.DB
            .prepare(
                `SELECT id
                 FROM devices
                 WHERE owner_uid = ?
                   AND device_fingerprint_hash = ?
                   AND disconnected_at IS NULL
                 LIMIT 1`
            )
            .bind(
                pairingCode.owner_uid,
                fingerprintHash
            )
            .first();

        if (racedDevice) {
            return reconnectExistingDevice(
                env,
                racedDevice,
                pairingCode,
                zredroidUid,
                normalizedName,
                normalizedPlatform,
                fingerprintHash
            );
        }

        throw error;
    }
}
