import {
    verifyFirebaseToken
} from "../auth/firebase_auth.js";

import {
    createOrRotatePairingCode
} from "./pairing/pairing_service.js";

import {
    connectZredroid
} from "./pairing/zredroid_pairing.js";

function jsonResponse(data, status = 200) {
    return new Response(JSON.stringify(data), {
        status,
        headers: {
            "Content-Type": "application/json; charset=utf-8",
            "Cache-Control": "no-store"
        }
    });
}

export default {
    async fetch(request, env) {
        const url = new URL(request.url);

        if (
            request.method === "GET" &&
            url.pathname === "/health"
        ) {
            try {
                const result = await env.DB
                    .prepare("SELECT 1 AS connected")
                    .first();

                if (!result || result.connected !== 1) {
                    throw new Error("Database unavailable");
                }

                return jsonResponse({
                    success: true,
                    service: "zradroid-api",
                    database: "connected"
                });
            } catch {
                return jsonResponse({
                    success: false,
                    service: "zradroid-api",
                    database: "disconnected"
                }, 503);
            }
        }

        if (
            request.method === "GET" &&
            url.pathname === "/api/me"
        ) {
            const auth = await verifyFirebaseToken(
                request,
                env
            );

            if (!auth.success) {
                return jsonResponse({
                    success: false,
                    error: auth.error
                }, auth.status);
            }

            return jsonResponse({
                success: true,
                user: {
                    uid: auth.uid,
                    email: auth.email
                }
            });
        }

        if (
            request.method === "POST" &&
            url.pathname === "/api/pairing/code"
        ) {
            const auth = await verifyFirebaseToken(
                request,
                env
            );

            if (!auth.success) {
                return jsonResponse({
                    success: false,
                    error: auth.error
                }, auth.status);
            }

            try {
                const result = await createOrRotatePairingCode(
                    env,
                    auth.uid
                );

                const { status, ...response } = result;

                return jsonResponse(
                    response,
                    status ?? 200
                );
            } catch {
                return jsonResponse({
                    success: false,
                    error: "Unable to create pairing code."
                }, 500);
            }
        }

        if (
            request.method === "POST" &&
            url.pathname === "/api/pairing/connect"
        ) {
            const auth = await verifyFirebaseToken(
                request,
                env
            );

            if (!auth.success) {
                return jsonResponse({
                    success: false,
                    error: auth.error
                }, auth.status);
            }

            try {
                const body = await request.json();

                const result = await connectZredroid(
                    env,
                    auth.uid,
                    body
                );

                const { status, ...response } = result;

                return jsonResponse(
                    response,
                    status ?? 200
                );
            } catch {
                return jsonResponse({
                    success: false,
                    error: "Unable to connect Zredroid."
                }, 500);
            }
        }

        return jsonResponse({
            success: false,
            error: "Endpoint not found"
        }, 404);
    }
};
