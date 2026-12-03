
export async function disconnectDevice(
    env,
    ownerUid,
    deviceId
) {
    if (
        typeof ownerUid !== "string" ||
        ownerUid.trim().length === 0
    ) {
        return {
            success: false,
            status: 401,
            error: "Invalid parent account."
        };
    }

    if (
        typeof deviceId !== "string" ||
        deviceId.trim().length === 0
    ) {
        return {
            success: false,
            status: 400,
            error: "Invalid device ID."
        };
    }

    const result = await env.DB
        .prepare(
            `UPDATE devices
             SET disconnected_at = CURRENT_TIMESTAMP
             WHERE id = ?
               AND owner_uid = ?
               AND disconnected_at IS NULL`
        )
        .bind(deviceId, ownerUid)
        .run();

    if (Number(result?.meta?.changes ?? 0) !== 1) {
        return {
            success: false,
            status: 404,
            error: "Connected device was not found."
        };
    }

    return {
        success: true,
        message: "Device disconnected successfully.",
        deviceId
    };
}
