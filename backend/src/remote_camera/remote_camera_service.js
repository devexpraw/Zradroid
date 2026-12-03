
import {
    hasRemoteCameraConsent
} from "./remote_camera_consent_service.js";

function makeSessionId() {
    return crypto.randomUUID();
}

export async function createRemoteCameraSession(
    env,
    ownerUid,
    deviceId
) {
    if (
        typeof ownerUid !== "string" ||
        !ownerUid.trim() ||
        typeof deviceId !== "string" ||
        !deviceId.trim()
    ) {
        return {
            success: false,
            status: 400,
            error: "A valid device is required."
        };
    }

    const device = await env.DB.prepare(
        `SELECT id, device_name
         FROM devices
         WHERE id = ?
           AND owner_uid = ?
           AND disconnected_at IS NULL
         LIMIT 1`
    ).bind(deviceId, ownerUid).first();

    if (!device) {
        return {
            success: false,
            status: 404,
            error: "Connected device not found."
        };
    }

    const consentEnabled = await hasRemoteCameraConsent(
        env,
        deviceId
    );

    if (!consentEnabled) {
        return {
            success: false,
            status: 403,
            error: "Remote Camera consent has not been enabled on this device."
        };
    }

    const sessionId = makeSessionId();

    const result = await env.DB.prepare(
        `INSERT INTO feature_sessions (
            id,
            device_id,
            feature_type,
            status,
            started_at
        )
        SELECT
            ?,
            ?,
            'remote_camera',
            'active',
            CURRENT_TIMESTAMP
        WHERE EXISTS (
            SELECT 1
            FROM remote_camera_consents
            WHERE device_id = ?
              AND enabled = 1
        )
        AND NOT EXISTS (
            SELECT 1
            FROM feature_sessions
            WHERE device_id = ?
              AND feature_type = 'remote_camera'
              AND status IN ('pending', 'active')
        )`
    ).bind(
        sessionId,
        deviceId,
        deviceId,
        deviceId
    ).run();

    if (Number(result?.meta?.changes ?? 0) !== 1) {
        return {
            success: false,
            status: 409,
            error: "Consent is disabled or a remote camera session is already pending or active."
        };
    }

    return {
        success: true,
        session: {
            id: sessionId,
            deviceId,
            deviceName: device.device_name,
            feature: "remote_camera",
            status: "active"
        }
    };
}

export async function getRemoteCameraSessionForParent(
    env,
    ownerUid,
    sessionId
) {
    const session = await env.DB.prepare(
        `SELECT
            s.id,
            s.device_id AS deviceId,
            d.device_name AS deviceName,
            s.status,
            s.created_at AS createdAt,
            s.started_at AS startedAt,
            s.ended_at AS endedAt
         FROM feature_sessions s
         INNER JOIN devices d ON d.id = s.device_id
         WHERE s.id = ?
           AND s.feature_type = 'remote_camera'
           AND d.owner_uid = ?
         LIMIT 1`
    ).bind(sessionId, ownerUid).first();

    if (!session) {
        return {
            success: false,
            status: 404,
            error: "Remote camera session not found."
        };
    }

    return {
        success: true,
        session
    };
}

export async function getRemoteCameraSessionForDevice(
    env,
    deviceId
) {
    const session = await env.DB.prepare(
        `SELECT
            id,
            status,
            created_at AS createdAt,
            started_at AS startedAt,
            ended_at AS endedAt
         FROM feature_sessions
         WHERE device_id = ?
           AND feature_type = 'remote_camera'
           AND status IN ('pending', 'active')
         ORDER BY created_at DESC
         LIMIT 1`
    ).bind(deviceId).first();

    return {
        success: true,
        session: session ?? null
    };
}

export async function respondToRemoteCameraSession(
    env,
    deviceId,
    sessionId,
    accepted
) {
    if (typeof accepted !== "boolean") {
        return {
            success: false,
            status: 400,
            error: "A valid session response is required."
        };
    }

    const nextStatus = accepted ? "active" : "cancelled";

    const result = await env.DB.prepare(
        `UPDATE feature_sessions
         SET status = ?,
             started_at = CASE
                 WHEN ? = 'active' THEN CURRENT_TIMESTAMP
                 ELSE started_at
             END,
             ended_at = CASE
                 WHEN ? = 'cancelled' THEN CURRENT_TIMESTAMP
                 ELSE ended_at
             END
         WHERE id = ?
           AND device_id = ?
           AND feature_type = 'remote_camera'
           AND status = 'pending'`
    ).bind(
        nextStatus,
        nextStatus,
        nextStatus,
        sessionId,
        deviceId
    ).run();

    if (Number(result?.meta?.changes ?? 0) !== 1) {
        return {
            success: false,
            status: 409,
            error: "This session is no longer awaiting a response."
        };
    }

    return {
        success: true,
        session: {
            id: sessionId,
            status: nextStatus
        }
    };
}

export async function endRemoteCameraSession(
    env,
    ownerUid,
    sessionId
) {
    const result = await env.DB.prepare(
        `UPDATE feature_sessions
         SET status = 'completed',
             ended_at = CURRENT_TIMESTAMP
         WHERE id = ?
           AND feature_type = 'remote_camera'
           AND status IN ('pending', 'active')
           AND device_id IN (
               SELECT id
               FROM devices
               WHERE owner_uid = ?
           )`
    ).bind(sessionId, ownerUid).run();

    if (Number(result?.meta?.changes ?? 0) !== 1) {
        return {
            success: false,
            status: 404,
            error: "Remote camera session not found."
        };
    }

    return {
        success: true,
        session: {
            id: sessionId,
            status: "completed"
        }
    };
}
