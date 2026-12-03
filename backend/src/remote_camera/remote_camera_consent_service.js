export async function setRemoteCameraConsent(
    env,
    deviceId,
    enabled
) {
    if (
        typeof deviceId !== "string" ||
        !deviceId.trim() ||
        typeof enabled !== "boolean"
    ) {
        return {
            success: false,
            status: 400,
            error: "Invalid remote camera consent."
        };
    }

    await env.DB.prepare(
        `INSERT INTO remote_camera_consents (
            device_id,
            enabled,
            updated_at
        )
        VALUES (?, ?, CURRENT_TIMESTAMP)
        ON CONFLICT(device_id)
        DO UPDATE SET
            enabled = excluded.enabled,
            updated_at = CURRENT_TIMESTAMP`
    ).bind(
        deviceId,
        enabled ? 1 : 0
    ).run();

    return {
        success: true,
        consentEnabled: enabled
    };
}

export async function hasRemoteCameraConsent(
    env,
    deviceId
) {
    const result = await env.DB.prepare(
        `SELECT enabled
         FROM remote_camera_consents
         WHERE device_id = ?
         LIMIT 1`
    ).bind(deviceId).first();

    return Number(result?.enabled ?? 0) === 1;
}
