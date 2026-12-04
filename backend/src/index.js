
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
    recordDeviceHeartbeat,
    saveDeviceLocation,
    getDeviceLocations,
    getDeviceRouteDates,
    getDeviceRouteHistory
} from "./location/location_service.js";

import {
    disconnectDevice
} from "./location/disconnect_device.js";

import {
    createRemoteCameraSession,
    getRemoteCameraSessionForParent,
    getRemoteCameraSessionForDevice,
    respondToRemoteCameraSession,
    endRemoteCameraSession
} from "./remote_camera/remote_camera_service.js";

import {
    setRemoteCameraConsent
} from "./remote_camera/remote_camera_consent_service.js";

function jsonResponse(data, status = 200) {
    return new Response(JSON.stringify(data), {
        status,
        headers: {
            "Content-Type": "application/json; charset=utf-8",
            "Cache-Control": "no-store"
        }
    });
}

function resultResponse(result) {
    const { status, ...response } = result;

    return jsonResponse(
        response,
        status ?? 200
    );
}

function logServerError(context, error) {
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

async function authenticateParent(request, env) {
    return verifyFirebaseToken(request, env);
}

async function authenticateChild(request, env) {
    return authenticateDevice(request, env);
}

export default {
    async fetch(request, env) {
        const url = new URL(request.url);
        const path = url.pathname;
        const method = request.method;

        // Health check
        if (method === "GET" && path === "/health") {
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
        if (method === "GET" && path === "/api/me") {
            try {
                const auth = await authenticateParent(request, env);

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
                logServerError(
                    "Firebase account verification failed",
                    error
                );

                return jsonResponse({
                    success: false,
                    error: "Unable to verify account."
                }, 500);
            }
        }

        // Generate pairing code
        if (method === "POST" && path === "/api/pairing/code") {
            try {
                const auth = await authenticateParent(request, env);

                if (!auth.success) {
                    return jsonResponse({
                        success: false,
                        error: auth.error
                    }, auth.status);
                }

                const result = await createOrRotatePairingCode(
                    env,
                    auth.uid
                );

                return resultResponse(result);
            } catch (error) {
                logServerError(
                    "Pairing code generation failed",
                    error
                );

                return jsonResponse({
                    success: false,
                    error: "Unable to create pairing code."
                }, 500);
            }
        }

        // Connect Zredroid
        if (method === "POST" && path === "/api/pairing/connect") {
            try {
                const auth = await authenticateParent(request, env);

                if (!auth.success) {
                    return jsonResponse({
                        success: false,
                        error: auth.error
                    }, auth.status);
                }

                const body = await request.json();

                const result = await connectZredroid(
                    env,
                    auth.uid,
                    body
                );

                return resultResponse(result);
            } catch (error) {
                logServerError("Zredroid connection failed", error);

                return jsonResponse({
                    success: false,
                    error: "Unable to connect Zredroid."
                }, 500);
            }
        }

        // Receive GPS location from Zredroid
        if (method === "POST" && path === "/api/location") {
            try {
                const deviceAuth = await authenticateChild(
                    request,
                    env
                );

                if (!deviceAuth.success) {
                    return jsonResponse({
                        success: false,
                        error: deviceAuth.error
                    }, deviceAuth.status);
                }

                const body = await request.json();

                const result = await saveDeviceLocation(
                    env,
                    deviceAuth.device.id,
                    body
                );

                return resultResponse(result);
            } catch (error) {
                logServerError("GPS location save failed", error);

                return jsonResponse({
                    success: false,
                    error: "Unable to save GPS location."
                }, 500);
            }
        }

        // Receive heartbeat from Zredroid
        if (
            method === "POST" &&
            path === "/api/device/heartbeat"
        ) {
            try {
                const deviceAuth = await authenticateChild(
                    request,
                    env
                );

                if (!deviceAuth.success) {
                    return jsonResponse({
                        success: false,
                        error: deviceAuth.error
                    }, deviceAuth.status);
                }

                const result = await recordDeviceHeartbeat(
                    env,
                    deviceAuth.device.id
                );

                return resultResponse(result);
            } catch (error) {
                logServerError(
                    "Device heartbeat failed",
                    error
                );

                return jsonResponse({
                    success: false,
                    error: "Unable to record device heartbeat."
                }, 500);
            }
        }

        // Get connected devices and latest GPS locations
        if (
            method === "GET" &&
            path === "/api/devices/locations"
        ) {
            try {
                const auth = await authenticateParent(request, env);

                if (!auth.success) {
                    return jsonResponse({
                        success: false,
                        error: auth.error
                    }, auth.status);
                }

                const result = await getDeviceLocations(
                    env,
                    auth.uid
                );

                return jsonResponse(result);
            } catch (error) {
                logServerError(
                    "Device locations retrieval failed",
                    error
                );

                return jsonResponse({
                    success: false,
                    error: "Unable to retrieve device locations."
                }, 500);
            }
        }

        // Parent retrieves available route history dates
        if (
            method === "GET" &&
            path === "/api/devices/route-dates"
        ) {
            try {
                const auth = await authenticateParent(request, env);

                if (!auth.success) {
                    return jsonResponse({
                        success: false,
                        error: auth.error
                    }, auth.status);
                }

                const deviceId = url.searchParams.get("deviceId");

                const result = await getDeviceRouteDates(
                    env,
                    auth.uid,
                    deviceId
                );

                return resultResponse(result);
            } catch (error) {
                logServerError(
                    "Device route dates retrieval failed",
                    error
                );

                return jsonResponse({
                    success: false,
                    error: "Unable to retrieve device route dates."
                }, 500);
            }
        }

        // Parent retrieves one Child device route history
        if (
            method === "GET" &&
            path === "/api/devices/route-history"
        ) {
            try {
                const auth = await authenticateParent(request, env);

                if (!auth.success) {
                    return jsonResponse({
                        success: false,
                        error: auth.error
                    }, auth.status);
                }

                const deviceId = url.searchParams.get("deviceId");
                const date = url.searchParams.get("date");

                const result = await getDeviceRouteHistory(
                    env,
                    auth.uid,
                    deviceId,
                    date
                );

                return resultResponse(result);
            } catch (error) {
                logServerError(
                    "Device route history retrieval failed",
                    error
                );

                return jsonResponse({
                    success: false,
                    error: "Unable to retrieve device route history."
                }, 500);
            }
        }

        // Parent disconnects a Child device
        if (
            method === "POST" &&
            path === "/api/devices/disconnect"
        ) {
            try {
                const auth = await authenticateParent(request, env);

                if (!auth.success) {
                    return jsonResponse({
                        success: false,
                        error: auth.error
                    }, auth.status);
                }

                const body = await request.json();

                const result = await disconnectDevice(
                    env,
                    auth.uid,
                    body.deviceId
                );

                return resultResponse(result);
            } catch (error) {
                logServerError(
                    "Device disconnection failed",
                    error
                );

                return jsonResponse({
                    success: false,
                    error: "Unable to disconnect device."
                }, 500);
            }
        }

        // Child disconnects its own device using its device token
        if (
            method === "POST" &&
            path === "/api/device/disconnect-self"
        ) {
            try {
                const deviceAuth = await authenticateChild(
                    request,
                    env
                );

                if (!deviceAuth.success) {
                    return jsonResponse({
                        success: false,
                        error: deviceAuth.error
                    }, deviceAuth.status);
                }

                const result = await disconnectDevice(
                    env,
                    deviceAuth.device.owner_uid,
                    deviceAuth.device.id
                );

                return resultResponse(result);
            } catch (error) {
                logServerError(
                    "Child self-disconnection failed",
                    error
                );

                return jsonResponse({
                    success: false,
                    error: "Unable to disconnect this device."
                }, 500);
            }
        }

        // ==========================================
        // REMOTE CAMERA CONSENT
        // ==========================================

        // Child enables or revokes remote camera consent
        if (
            method === "POST" &&
            path === "/api/remote-camera/consent"
        ) {
            try {
                const deviceAuth = await authenticateChild(
                    request,
                    env
                );

                if (!deviceAuth.success) {
                    return jsonResponse({
                        success: false,
                        error: deviceAuth.error
                    }, deviceAuth.status);
                }

                const body = await request.json();

                const result = await setRemoteCameraConsent(
                    env,
                    deviceAuth.device.id,
                    body.enabled
                );

                return resultResponse(result);
            } catch (error) {
                logServerError(
                    "Remote camera consent update failed",
                    error
                );

                return jsonResponse({
                    success: false,
                    error: "Unable to update remote camera consent."
                }, 500);
            }
        }

        // ==========================================
        // REMOTE CAMERA
        // ==========================================

        // Parent creates a camera session
        if (
            method === "POST" &&
            path === "/api/remote-camera/sessions"
        ) {
            try {
                const auth = await authenticateParent(request, env);

                if (!auth.success) {
                    return jsonResponse({
                        success: false,
                        error: auth.error
                    }, auth.status);
                }

                const body = await request.json();

                const result = await createRemoteCameraSession(
                    env,
                    auth.uid,
                    body.deviceId
                );

                return resultResponse(result);
            } catch (error) {
                logServerError(
                    "Remote camera session creation failed",
                    error
                );

                return jsonResponse({
                    success: false,
                    error: "Unable to create remote camera session."
                }, 500);
            }
        }

        // Parent gets a specific camera session
        const sessionMatch = path.match(
            /^\/api\/remote-camera\/sessions\/([a-f0-9-]+)$/i
        );

        if (method === "GET" && sessionMatch) {
            try {
                const auth = await authenticateParent(request, env);

                if (!auth.success) {
                    return jsonResponse({
                        success: false,
                        error: auth.error
                    }, auth.status);
                }

                const result = await getRemoteCameraSessionForParent(
                    env,
                    auth.uid,
                    sessionMatch[1]
                );

                return resultResponse(result);
            } catch (error) {
                logServerError(
                    "Remote camera session retrieval failed",
                    error
                );

                return jsonResponse({
                    success: false,
                    error: "Unable to retrieve remote camera session."
                }, 500);
            }
        }

        // Parent ends a camera session
        const endMatch = path.match(
            /^\/api\/remote-camera\/sessions\/([a-f0-9-]+)\/end$/i
        );

        if (method === "POST" && endMatch) {
            try {
                const auth = await authenticateParent(request, env);

                if (!auth.success) {
                    return jsonResponse({
                        success: false,
                        error: auth.error
                    }, auth.status);
                }

                const result = await endRemoteCameraSession(
                    env,
                    auth.uid,
                    endMatch[1]
                );

                return resultResponse(result);
            } catch (error) {
                logServerError(
                    "Remote camera session termination failed",
                    error
                );

                return jsonResponse({
                    success: false,
                    error: "Unable to end remote camera session."
                }, 500);
            }
        }

        // Child checks for a pending camera request
        if (
            method === "GET" &&
            path === "/api/remote-camera/pending-session"
        ) {
            try {
                const deviceAuth = await authenticateChild(
                    request,
                    env
                );

                if (!deviceAuth.success) {
                    return jsonResponse({
                        success: false,
                        error: deviceAuth.error
                    }, deviceAuth.status);
                }

                const result = await getRemoteCameraSessionForDevice(
                    env,
                    deviceAuth.device.id
                );

                return resultResponse(result);
            } catch (error) {
                logServerError(
                    "Remote camera pending-session check failed",
                    error
                );

                return jsonResponse({
                    success: false,
                    error: "Unable to check camera session."
                }, 500);
            }
        }

        // Child accepts or rejects a camera request
        const respondMatch = path.match(
            /^\/api\/remote-camera\/sessions\/([a-f0-9-]+)\/respond$/i
        );

        if (method === "POST" && respondMatch) {
            try {
                const deviceAuth = await authenticateChild(
                    request,
                    env
                );

                if (!deviceAuth.success) {
                    return jsonResponse({
                        success: false,
                        error: deviceAuth.error
                    }, deviceAuth.status);
                }

                const body = await request.json();

                const result = await respondToRemoteCameraSession(
                    env,
                    deviceAuth.device.id,
                    respondMatch[1],
                    body.accepted
                );

                return resultResponse(result);
            } catch (error) {
                logServerError(
                    "Remote camera session response failed",
                    error
                );

                return jsonResponse({
                    success: false,
                    error: "Unable to respond to camera request."
                }, 500);
            }
        }

        return jsonResponse({
            success: false,
            error: "Endpoint not found"
        }, 404);
    }
};
