const CODE_MIN = 100000;
const CODE_RANGE = 900000;

function validateSecret(secret) {
    if (typeof secret !== "string" || secret.length < 32) {
        throw new Error(
            "PAIRING_CODE_SECRET must contain at least 32 characters."
        );
    }
}

export function isValidPairingCode(code) {
    return (
        typeof code === "string" &&
        /^[0-9]{6}$/.test(code)
    );
}

export async function hashPairingCode(code, secret) {
    validateSecret(secret);

    if (!isValidPairingCode(code)) {
        throw new Error("Invalid pairing code format.");
    }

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

    const message = new TextEncoder().encode(
        `zradroid:pairing:v1:${code}`
    );

    const signature = await crypto.subtle.sign(
        "HMAC",
        key,
        message
    );

    return Array.from(new Uint8Array(signature))
        .map(byte => byte.toString(16).padStart(2, "0"))
        .join("");
}

export async function generatePairingCode(secret) {
    validateSecret(secret);

    const limit =
        Math.floor(0x100000000 / CODE_RANGE) * CODE_RANGE;

    const random = new Uint32Array(1);
    let value;

    do {
        crypto.getRandomValues(random);
        value = random[0];
    } while (value >= limit);

    const code = String(
        CODE_MIN + (value % CODE_RANGE)
    );

    const codeHash = await hashPairingCode(code, secret);

    return {
        code,
        codeHash
    };
}

export async function verifyPairingCode(
    code,
    storedHash,
    secret
) {
    if (!isValidPairingCode(code)) {
        return false;
    }

    if (
        typeof storedHash !== "string" ||
        !/^[a-f0-9]{64}$/i.test(storedHash)
    ) {
        return false;
    }

    const calculatedHash = await hashPairingCode(
        code,
        secret
    );

    const a = new TextEncoder().encode(calculatedHash);
    const b = new TextEncoder().encode(storedHash.toLowerCase());

    let difference = 0;

    for (let i = 0; i < a.length; i++) {
        difference |= a[i] ^ b[i];
    }

    return difference === 0;
}
