import {
    generatePairingCode
} from "./pairing_code.js";

const MAX_ZREDROID_DEVICES = 4;

function validateZradroidUid(uid) {
    if (
        typeof uid !== "string" ||
        uid.trim().length === 0
    ) {
        throw new Error("Invalid Zradroid account.");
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

export async function countActiveZredroidDevices(
    env,
    uid
) {
    validateZradroidUid(uid);

    const result = await env.DB
        .prepare(
            `SELECT COUNT(*) AS total
             FROM devices
             WHERE owner_uid = ?
               AND disconnected_at IS NULL`
        )
        .bind(uid)
        .first();

    return Number(result?.total ?? 0);
}

export async function createOrRotatePairingCode(
    env,
    uid
) {
    validateZradroidUid(uid);
    validatePairingSecret(env);

    const activeDevices = await countActiveZredroidDevices(
        env,
        uid
    );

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
            .bind(uid),

        env.DB
            .prepare(
                `INSERT INTO pairing_codes (
                    id,
                    owner_uid,
                    code_hash
                 ) VALUES (?, ?, ?)`
            )
            .bind(pairingCodeId, uid, codeHash)
    ]);

    return {
        success: true,
        code,
        pairingCodeId,
        activeDevices,
        maxZredroidDevices: MAX_ZREDROID_DEVICES
    };
}

export {
    MAX_ZREDROID_DEVICES
};
