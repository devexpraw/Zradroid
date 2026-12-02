import {
    generatePairingCode
} from "./pairing_code.js";

const MAX_CHILD_DEVICES = 4;

function validateOwnerUid(ownerUid) {
    if (
        typeof ownerUid !== "string" ||
        ownerUid.trim().length === 0
    ) {
        throw new Error("Invalid Parent account.");
    }
}

function validatePairingSecret(env) {
    if (
        typeof env.PAIRING_CODE_SECRET !== "string" ||
        env.PAIRING_CODE_SECRET.length < 32
    ) {
        throw new Error("Pairing service is not configured.");
    }
}

export async function countActiveChildDevices(env, ownerUid) {
    validateOwnerUid(ownerUid);

    const result = await env.DB
        .prepare(
            `SELECT COUNT(*) AS total
             FROM devices
             WHERE owner_uid = ?
               AND disconnected_at IS NULL`
        )
        .bind(ownerUid)
        .first();

    return Number(result?.total ?? 0);
}

export async function createOrRotatePairingCode(env, ownerUid) {
    validateOwnerUid(ownerUid);
    validatePairingSecret(env);

    const activeDevices = await countActiveChildDevices(
        env,
        ownerUid
    );

    if (activeDevices >= MAX_CHILD_DEVICES) {
        return {
            success: false,
            status: 409,
            error: "Maximum of 4 connected Child devices reached."
        };
    }

    const { code, codeHash } = await generatePairingCode(
        env.PAIRING_CODE_SECRET
    );

    const pairingCodeId = crypto.randomUUID();

    await env.DB.batch([
        env.DB
            .prepare(
                `UPDATE pairing_codes
                 SET revoked_at = CURRENT_TIMESTAMP
                 WHERE owner_uid = ?
                   AND revoked_at IS NULL`
            )
            .bind(ownerUid),

        env.DB
            .prepare(
                `INSERT INTO pairing_codes (
                    id,
                    owner_uid,
                    code_hash
                 ) VALUES (?, ?, ?)`
            )
            .bind(pairingCodeId, ownerUid, codeHash)
    ]);

    return {
        success: true,
        code,
        pairingCodeId,
        activeDevices,
        maxChildDevices: MAX_CHILD_DEVICES
    };
}

export {
    MAX_CHILD_DEVICES
};
