const WIB_TIME_ZONE = "Asia/Jakarta";
const ROUTE_DAY_START_HOUR = 7;

function getWibDateKey(timestamp) {
    const date = new Date(timestamp);

    if (Number.isNaN(date.getTime())) {
        throw new Error("Invalid timestamp.");
    }

    // A route day starts at 07:00 WIB.
    const routeDate = new Date(
        date.getTime() - ROUTE_DAY_START_HOUR * 60 * 60 * 1000
    );

    const parts = new Intl.DateTimeFormat("en-CA", {
        timeZone: WIB_TIME_ZONE,
        year: "numeric",
        month: "2-digit",
        day: "2-digit"
    }).formatToParts(routeDate);

    const values = Object.fromEntries(
        parts.map(part => [part.type, part.value])
    );

    return `${values.year}-${values.month}-${values.day}`;
}

function validateLocationPoint(point) {
    if (!point || typeof point !== "object") {
        throw new Error("Invalid GPS location data.");
    }

    if (
        point.latitude === null ||
        point.latitude === undefined ||
        String(point.latitude).trim() === "" ||
        point.longitude === null ||
        point.longitude === undefined ||
        String(point.longitude).trim() === "" ||
        point.recordedAt === null ||
        point.recordedAt === undefined ||
        String(point.recordedAt).trim() === ""
    ) {
        throw new Error("Invalid GPS location data.");
    }

    const latitude = Number(point.latitude);
    const longitude = Number(point.longitude);
    const recordedDate = new Date(point.recordedAt);

    if (
        !Number.isFinite(latitude) ||
        !Number.isFinite(longitude) ||
        latitude < -90 ||
        latitude > 90 ||
        longitude < -180 ||
        longitude > 180 ||
        Number.isNaN(recordedDate.getTime())
    ) {
        throw new Error("Invalid GPS location data.");
    }

    return {
        latitude,
        longitude,
        recordedAt: recordedDate.toISOString(),
        localDate: getWibDateKey(recordedDate)
    };
}

export {
    getWibDateKey,
    validateLocationPoint
};
