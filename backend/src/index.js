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

        if (request.method === "GET" && url.pathname === "/health") {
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
                return jsonResponse({
                    success: false,
                    service: "zradroid-api",
                    database: "disconnected"
                }, 503);
            }
        }

        return jsonResponse({
            success: false,
            error: "Endpoint not found"
        }, 404);
    }
};
