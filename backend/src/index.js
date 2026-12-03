import {
    verifyFirebaseToken
} from "../auth/firebase_auth.js";

import {
    createOrRotatePairingCode
} from "./pairing/pairing_service.js";

import {
    connectZredroid
} from "./pairing/zredroid_pairing.js";

import {
    authenticateDevice,
    saveDeviceLocation,
    getDeviceLocations
} from "./location/location_service.js";

function jsonResponse(data, status = 200) {
    return new Response(JSON.stringify(data), {
        status,
        headers: {
            "Content-Type": "application/json; charset=utf-8",
            "Cache-Control": "no-store"
        }
    });
}

function logServerError(context, error) {
    // Never log authorization headers, tokens, or secret values.
    console.error(context, {
        name: error instanceof Error
            ? error.name
            : "UnknownError",
        message: error instanceof Error
            ? error.message
            : "Unknown internal error",
        stack: error instanceof Error
            ? error.stack
            : undefined
    });
}

export default {
    async fetch(request, env) {
        const url = new URL(request.url);

        // Health check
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
            } catch (error) {
                logServerError("Health check failed", error);

                return jsonResponse({
                    success: false,
                    service: "zradroid-api",
                    database: "disconnected"
                }, 503);
            }
        }

        // Firebase account verification
        if (
            request.method === "GET" &&
            url.pathname === "/api/me"
        ) {
            try {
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
            } catch (error) {
                logServerError("Firebase account verification failed", error);

                return jsonResponse({
                    success: false,
                    error: "Unable to verify account."
                }, 500);
            }
        }

        // Generate pairing code
        if (
            request.method === "POST" &&
            url.pathname === "/api/pairing/code"
        ) {
            let auth;

            try {
                auth = await verifyFirebaseToken(
                    request,
                    env
                );

                if (!auth.success) {
                    return jsonResponse({
                        success: false,
                        error: auth.error
                    }, auth.status);
                }
            } catch (error) {
                logServerError("Pairing authentication failed", error);

                return jsonResponse({
                    success: false,
                    error: "Unable to authenticate pairing request."
                }, 500);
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
            } catch (error) {
                logServerError("Pairing code generation failed", error);

                return jsonResponse({
                    success: false,
                    error: "Unable to create pairing code."
                }, 500);
            }
        }

        // Connect Zredroid
        if (
            request.method === "POST" &&
            url.pathname === "/api/pairing/connect"
        ) {
            let auth;

            try {
                auth = await verifyFirebaseToken(
                    request,
                    env
                );

                if (!auth.success) {
                    return jsonResponse({
                        success: false,
                        error: auth.error
                    }, auth.status);
                }
            } catch (error) {
                logServerError("Zredroid authentication failed", error);

                return jsonResponse({
                    success: false,
                    error: "Unable to authenticate connection request."
                }, 500);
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
            } catch (error) {
                logServerError("Zredroid connection failed", error);

                return jsonResponse({
                    success: false,
                    error: "Unable to connect Zredroid."
                }, 500);
            }
        }

        // Receive GPS location from Zredroid
        if (
            request.method === "POST" &&
            url.pathname === "/api/location"
        ) {
            let deviceAuth;

            try {
                deviceAuth = await authenticateDevice(
                    request,
                    env
                );

                if (!deviceAuth.success) {
                    return jsonResponse({
                        success: false,
                        error: deviceAuth.error
                    }, deviceAuth.status);
                }
            } catch (error) {
                logServerError("Device authentication failed", error);

                return jsonResponse({
                    success: false,
                    error: "Unable to authenticate device."
                }, 500);
            }

            try {
                const body = await request.json();

                const result = await saveDeviceLocation(
                    env,
                    deviceAuth.device.id,
                    body
                );

                const { status, ...response } = result;

                return jsonResponse(
                    response,
                    status ?? 200
                );
            } catch (error) {
                logServerError("GPS location save failed", error);

                return jsonResponse({
                    success: false,
                    error: "Unable to save GPS location."
                }, 500);
            }
        }

        // Get connected devices and latest GPS locations
        if (
            request.method === "GET" &&
            url.pathname === "/api/devices/locations"
        ) {
            let auth;

            try {
                auth = await verifyFirebaseToken(
                    request,
                    env
                );

                if (!auth.success) {
                    return jsonResponse({
                        success: false,
                        error: auth.error
                    }, auth.status);
                }
            } catch (error) {
                logServerError("Device list authentication failed", error);

                return jsonResponse({
                    success: false,
                    error: "Unable to authenticate device list request."
                }, 500);
            }

            try {
                const result = await getDeviceLocations(
                    env,
                    auth.uid
                );

                return jsonResponse(result);
            } catch (error) {
                logServerError("Device locations retrieval failed", error);

                return jsonResponse({
                    success: false,
                    error: "Unable to retrieve device locations."
                }, 500);
            }
        }

        return jsonResponse({
            success: false,
            error: "Endpoint not found"
        }, 404);
    }
};
