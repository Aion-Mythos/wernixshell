// Sunrise and sunset for a place and a day, worked out locally (no network). Used for "dark after sunset" and the night light.
// This is the standard NOAA sunrise equation; the result is accurate to a few minutes.
.pragma library

const rad = d => d * Math.PI / 180;

// Returns { sunrise, sunset } as Dates for the day of `date` at (lat, lon) in degrees, or null in polar day/night.
function times(date, lat, lon) {
    const day = Math.floor((Date.UTC(date.getFullYear(), date.getMonth(), date.getDate()) - Date.UTC(date.getFullYear(), 0, 0)) / 86400000);
    const g = 2 * Math.PI / 365 * (day - 1);                                   // fractional year, radians
    const eqTime = 229.18 * (0.000075 + 0.001868 * Math.cos(g) - 0.032077 * Math.sin(g) - 0.014615 * Math.cos(2 * g) - 0.040849 * Math.sin(2 * g));
    const decl = 0.006918 - 0.399912 * Math.cos(g) + 0.070257 * Math.sin(g) - 0.006758 * Math.cos(2 * g) + 0.000907 * Math.sin(2 * g) - 0.002697 * Math.cos(3 * g) + 0.00148 * Math.sin(3 * g);
    const cosH = (Math.cos(rad(90.833)) - Math.sin(rad(lat)) * Math.sin(decl)) / (Math.cos(rad(lat)) * Math.cos(decl));
    if (cosH > 1 || cosH < -1) return null;                                    // sun never rises / never sets
    const h = Math.acos(cosH) * 180 / Math.PI;                                 // half day length in degrees
    const utcMinutes = m => new Date(Date.UTC(date.getFullYear(), date.getMonth(), date.getDate()) + m * 60000);
    return { sunrise: utcMinutes(720 - 4 * (lon + h) - eqTime), sunset: utcMinutes(720 - 4 * (lon - h) - eqTime) };
}

// True between sunset and the next sunrise.
function isNight(now, lat, lon) {
    const t = times(now, lat, lon);
    if (!t) {                                                                  // polar day or night: dark in the local winter
        const m = now.getMonth();
        return lat > 0 ? (m < 3 || m > 8) : (m >= 3 && m <= 8);
    }
    return now < t.sunrise || now >= t.sunset;
}

// "HH:MM" strings: is `now` inside the dark window (it may wrap past midnight, e.g. 19:00 to 07:00)?
function inWindow(now, from, until) {
    const mins = s => { const m = /^(\d{1,2}):(\d{2})$/.exec(s); return m ? (+m[1]) * 60 + (+m[2]) : -1; };
    const a = mins(from), b = mins(until), n = now.getHours() * 60 + now.getMinutes();
    if (a < 0 || b < 0 || a === b) return false;
    return a < b ? n >= a && n < b : n >= a || n < b;
}

// ---- the night light (services/NightLight) ----
// `plan` is { mode: "manual" | "time" | "sunset", on, from, until, latitude, longitude }.
// What the schedule says at `now`. "sunset" stays off while the place is not known.
function scheduled(plan, now) {
    if (plan.mode === "time") return inWindow(now, plan.from, plan.until);
    return plan.latitude !== null && plan.longitude !== null && isNight(now, plan.latitude, plan.longitude);
}

// When the schedule next turns on or off (milliseconds). One that does not change (polar night, no place) counts as a day.
function nextChange(plan, now) {
    const before = scheduled(plan, now), start = Math.floor(now.getTime() / 60000);
    let i = 1;
    while (i < 1440 && scheduled(plan, new Date((start + i) * 60000)) === before) i++;
    return (start + i) * 60000;
}

// Is the light on? `override` ({ on, until } or null) is a switch by hand; the schedule takes over again at `until`.
function isOn(plan, now, override) {
    if (plan.mode === "manual") return plan.on;
    return override && now.getTime() < override.until ? override.on : scheduled(plan, now);
}
