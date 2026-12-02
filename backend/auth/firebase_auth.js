let cachedKeys = null;
let cacheExpiresAt = 0;

function decodeBase64Url(value) {
    const normalized = value
        .replace(/-/g, "+")
        .replace(/_/g, "/");

    const padded = normalized.padEnd(
        Math.ceil(normalized.length / 4) * 4,
        "="
    );

    return Uint8Array.from(
        atob(padded),
        character => character.charCodeAt(0)
    );
}

function decodeJwtPart(value) {
    return JSON.parse(
        new TextDecoder().decode(decodeBase64Url(value))
    );
}

async function getFirebasePublicKeys() {
    const now = Date.now();

    if (cachedKeys && now < cacheExpiresAt) {
        return cachedKeys;
    }

    const response = await fetch(
        "https://www.googleapis.com/service_accounts/v1/jwk/securetoken@system.gserviceaccount.com"
    );

    if (!response.ok) {
        throw new Error("Firebase public keys unavailable");
    }

    const data = await response.json();

    if (!Array.isArray(data.keys)) {
        throw new Error("Invalid Firebase public keys");
    }

    cachedKeys = data.keys;

    const cacheControl =
        response.headers.get("Cache-Control") || "";

    const match = cacheControl.match(/max-age=(\d+)/);

    const maxAge = match
        ? Number(match[1])
        : 300;

    cacheExpiresAt = now + Math.min(maxAge, 3600) * 1000;

    return cachedKeys;
}

export async function verifyFirebaseToken(request, env) {
    const authorization = request.headers.get("Authorization");

    if (!authorization?.startsWith("Bearer ")) {
        return {
            success: false,
            status: 401,
            error: "Missing authentication token"
        };
    }

    const token = authorization.slice(7);

    if (token.length > 10000) {
        return {
            success: false,
            status: 401,
            error: "Token is too large"
        };
    }

    const parts = token.split(".");

    if (parts.length !== 3) {
        return {
            success: false,
            status: 401,
            error: "Invalid token format"
        };
    }

    try {
        const header = decodeJwtPart(parts[0]);
        const payload = decodeJwtPart(parts[1]);

        const now = Math.floor(Date.now() / 1000);
        const projectId = env.FIREBASE_PROJECT_ID;

        if (
            header.alg !== "RS256" ||
            header.typ !== "JWT" ||
            typeof header.kid !== "string" ||
            payload.aud !== projectId ||
            payload.iss !==
                `https://securetoken.google.com/${projectId}` ||
            typeof payload.sub !== "string" ||
            payload.sub.length === 0 ||
            payload.sub.length > 128 ||
            typeof payload.exp !== "number" ||
            typeof payload.iat !== "number" ||
            typeof payload.auth_time !== "number" ||
            payload.exp <= now - 30 ||
            payload.iat > now + 30 ||
            payload.auth_time > now + 30 ||
            payload.exp - payload.iat > 3600 ||
            (typeof payload.nbf === "number" && payload.nbf > now + 30)
        ) {
            throw new Error("Invalid Firebase token claims");
        }

        const keys = await getFirebasePublicKeys();

        const jwk = keys.find(
            key =>
                key.kid === header.kid &&
                key.kty === "RSA" &&
                key.alg === "RS256" &&
                key.use === "sig"
        );

        if (!jwk) {
            cachedKeys = null;
            cacheExpiresAt = 0;

            throw new Error("Firebase signing key not found");
        }

        const publicKey = await crypto.subtle.importKey(
            "jwk",
            jwk,
            {
                name: "RSASSA-PKCS1-v1_5",
                hash: "SHA-256"
            },
            false,
            ["verify"]
        );

        const valid = await crypto.subtle.verify(
            "RSASSA-PKCS1-v1_5",
            publicKey,
            decodeBase64Url(parts[2]),
            new TextEncoder().encode(
                `${parts[0]}.${parts[1]}`
            )
        );

        if (!valid) {
            throw new Error("Invalid token signature");
        }

        return {
            success: true,
            uid: payload.sub,
            email: payload.email ?? null
        };
    } catch {
        return {
            success: false,
            status: 401,
            error: "Invalid or expired Firebase token"
        };
    }
}
