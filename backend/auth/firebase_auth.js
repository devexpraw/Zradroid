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

        if (
            header.alg !== "RS256" ||
            header.kid === undefined ||
            payload.aud !== env.FIREBASE_PROJECT_ID ||
            payload.iss !==
                `https://securetoken.google.com/${env.FIREBASE_PROJECT_ID}` ||
            typeof payload.sub !== "string" ||
            payload.sub.length === 0 ||
            typeof payload.exp !== "number" ||
            payload.exp <= Math.floor(Date.now() / 1000)
        ) {
            throw new Error("Invalid token claims");
        }

        const response = await fetch(
            "https://www.googleapis.com/robot/v1/metadata/x509/securetoken@system.gserviceaccount.com"
        );

        if (!response.ok) {
            throw new Error("Unable to retrieve Firebase certificates");
        }

        const certificates = await response.json();
        const certificate = certificates[header.kid];

        if (!certificate) {
            throw new Error("Signing certificate not found");
        }

        const pem = certificate
            .replace(/-----BEGIN CERTIFICATE-----/g, "")
            .replace(/-----END CERTIFICATE-----/g, "")
            .replace(/\s/g, "");

        const binary = decodeBase64Url(
            pem.replace(/\+/g, "-").replace(/\//g, "_")
        );

        const cryptoKey = await crypto.subtle.importKey(
            "spki",
            binary,
            {
                name: "RSASSA-PKCS1-v1_5",
                hash: "SHA-256"
            },
            false,
            ["verify"]
        );

        const valid = await crypto.subtle.verify(
            "RSASSA-PKCS1-v1_5",
            cryptoKey,
            decodeBase64Url(parts[2]),
            new TextEncoder().encode(`${parts[0]}.${parts[1]}`)
        );

        if (!valid) {
            throw new Error("Invalid token signature");
        }

        const now = Math.floor(Date.now() / 1000);

        if (
            typeof payload.iat !== "number" ||
            payload.iat > now + 300 ||
            typeof payload.auth_time !== "number" ||
            payload.auth_time > now + 300 ||
            typeof payload.exp !== "number" ||
            payload.exp - payload.iat > 3600
        ) {
            throw new Error("Invalid token timestamps");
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
