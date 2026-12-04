
import {
    validateLocationPoint
} from "./location_history.js";

async function sha256(value) {
    const data = new TextEncoder().encode(value);
    const digest = await crypto.subtle.digest("SHA-256", data);

    return Array.from(new Uint8Array(digest))
        .map(byte => byte.toString(16).padStart(2, "0"))
        .join("");
}

export async function authenticateDevice(request, env) {
    const authorization = request.headers.get("Authorization");

    if (!authorization?.startsWith("Bearer ")) {
        return {
            success: false,
            status: 401,
            error: "Missing device token."
        };
    }

    const token = authorization.slice(7);

    if (!/^[a-f0-9]{64}$/i.test(token)) {
        return {
            success: false,
            status: 401,
            error: "Invalid device token."
        };
    }

    const tokenHash = await sha256(token);

    const device = await env.DB
        .prepare(
            `SELECT id, owner_uid, device_name
             FROM devices
             WHERE device_token_hash = ?
               AND disconnected_at IS NULL
             LIMIT 1`
        )
        .bind(tokenHash)
        .first();

    if (!device) {
        return {
            success: false,
            status: 401,
            error: "Device is not connected."
        };
    }

    return {
        success: true,
        device
    };
}

// Record a heartbeat from an authenticated Child device.
export async function recordDeviceHeartbeat(
    env,
    deviceId
) {
    const result = await env.DB
        .prepare(
            `UPDATE devices
             SET last_seen_at = CURRENT_TIMESTAMP
             WHERE id = ?
               AND disconnected_at IS NULL`
        )
        .bind(deviceId)
        .run();

    if (!result.meta || result.meta.changes !== 1) {
        return {
            success: false,
            status: 404,
            error: "Connected device not found."
        };
    }

    return {
        success: true,
        message: "Device heartbeat recorded.",
        lastSeenAt: new Date().toISOString()
    };
}

export async function saveDeviceLocation(
    env,
    deviceId,
    input
) {
    const latitude = Number(input?.latitude);
    const longitude = Number(input?.longitude);
    const accuracy = input?.accuracy == null
        ? null
        : Number(input.accuracy);

    if (
        accuracy !== null &&
        (!Number.isFinite(accuracy) ||
         accuracy < 0 ||
         accuracy > 100000)
    ) {
        return {
            success: false,
            status: 400,
            error: "Invalid GPS accuracy."
        };
    }

    let point;

    try {
        point = validateLocationPoint({
            latitude,
            longitude,
            recordedAt: input?.recordedAt
        });
    } catch {
        return {
            success: false,
            status: 400,
            error: "Invalid GPS location data."
        };
    }

    await env.DB.batch([
        env.DB
            .prepare(
                `INSERT INTO location_history (
                    device_id,
                    latitude,
                    longitude,
                    accuracy_m,
                    recorded_at,
                    local_date
                ) VALUES (?, ?, ?, ?, ?, ?)`
            )
            .bind(
                deviceId,
                point.latitude,
                point.longitude,
                accuracy,
                point.recordedAt,
                point.localDate
            ),

        env.DB
            .prepare(
                `UPDATE devices
                 SET last_seen_at = CURRENT_TIMESTAMP
                 WHERE id = ?
                   AND disconnected_at IS NULL`
            )
            .bind(deviceId)
    ]);

    return {
        success: true,
        message: "Location saved.",
        location: {
            latitude: point.latitude,
            longitude: point.longitude,
            accuracy,
            recordedAt: point.recordedAt,
            localDate: point.localDate
        }
    };
}

export async function getDeviceLocations(env, ownerUid) {
    const result = await env.DB
        .prepare(
            `SELECT
                d.id AS deviceId,
                d.device_name AS deviceName,
                d.platform,
                d.last_seen_at AS lastSeenAt,
                l.latitude,
                l.longitude,
                l.accuracy_m AS accuracy,
                l.recorded_at AS recordedAt,
                l.local_date AS localDate
             FROM devices d
             LEFT JOIN location_history l
                ON l.id = (
                    SELECT h.id
                    FROM location_history h
                    WHERE h.device_id = d.id
                    ORDER BY h.recorded_at DESC, h.id DESC
                    LIMIT 1
                )
             WHERE d.owner_uid = ?
               AND d.disconnected_at IS NULL
             ORDER BY d.created_at ASC`
        )
        .bind(ownerUid)
        .all();

    return {
        success: true,
        devices: result.results ?? []
    };
}

async function getOwnedDevice(env, ownerUid, deviceId) {
    if (
        typeof deviceId !== "string" ||
        deviceId.trim().length === 0
    ) {
        return null;
    }

    return await env.DB
        .prepare(
            `SELECT id, device_name, platform
             FROM devices
             WHERE id = ?
               AND owner_uid = ?
             LIMIT 1`
        )
        .bind(deviceId, ownerUid)
        .first();
}

// Get available WIB route dates for one Child device.
export async function getDeviceRouteDates(
    env,
    ownerUid,
    deviceId
) {
    const device = await getOwnedDevice(
        env,
        ownerUid,
        deviceId
    );

    if (!device) {
        return {
            success: false,
            status: 404,
            error: "Device not found."
        };
    }

    const result = await env.DB
        .prepare(
            `SELECT DISTINCT local_date AS date
             FROM location_history
             WHERE device_id = ?
             ORDER BY local_date DESC`
        )
        .bind(deviceId)
        .all();

    return {
        success: true,
        device: {
            deviceId: device.id,
            deviceName: device.device_name,
            platform: device.platform
        },
        dates: (result.results ?? []).map(row => row.date)
    };
}

// Get one Child device route for a selected WIB route date.
export async function getDeviceRouteHistory(
    env,
    ownerUid,
    deviceId,
    date
) {
    if (
        typeof date !== "string" ||
        !/^\d{4}-\d{2}-\d{2}$/.test(date)
    ) {
        return {
            success: false,
            status: 400,
            error: "Invalid route date. Use YYYY-MM-DD."
        };
    }

    const device = await getOwnedDevice(
        env,
        ownerUid,
        deviceId
    );

    if (!device) {
        return {
            success: false,
            status: 404,
            error: "Device not found."
        };
    }

    const result = await env.DB
        .prepare(
            `SELECT
                latitude,
                longitude,
                accuracy_m AS accuracy,
                recorded_at AS recordedAt,
                local_date AS localDate
             FROM location_history
             WHERE device_id = ?
               AND local_date = ?
             ORDER BY recorded_at ASC, id ASC`
        )
        .bind(deviceId, date)
        .all();

    return {
        success: true,
        device: {
            deviceId: device.id,
            deviceName: device.device_name,
            platform: device.platform
        },
        date,
        route: result.results ?? []
    };
}
