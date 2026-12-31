// Lock screen presets: the built-in looks, and turning your own look into JSON and back (export, import, save).
// A preset is { name, values }, where `values` holds some of the lock settings in KEYS. Everything that comes in from
// outside (an imported file) is checked key by key against the types of the current settings before it is used.
.pragma library

// The settings a preset covers. Not in it: the master switch, the fingerprint option, your name and message.
const KEYS = ["layout", "clockStyle", "clockFont", "clockScale", "clockColor", "clockPosition", "showSeconds", "showDate",
    "enterAnim", "unlockAnim", "bgSource", "bgBlur", "bgDim", "bgGrain",
    "widgetMedia", "widgetWeather", "widgetBattery", "widgetDate", "widgetNotifs", "mediaArtBackground", "notifPrivacy",
    "passwordStyle", "capsWarning", "showProfile", "greeting", "quickToggles",
    "screensaver", "screensaverMinutes"];

const BUILTIN = [
    { id: "honeycomb", name: "Honeycomb", about: "Hexagons, like the rest of the shell", values: {
        layout: "centred", clockStyle: "hexagons", clockFont: "auto", clockScale: 1, clockColor: "onSurface", clockPosition: "centre", showSeconds: true, showDate: true,
        enterAnim: "blur", unlockAnim: "slide", bgSource: "wallpaper", bgBlur: 0.5, bgDim: 0.4, bgGrain: 0.04,
        widgetMedia: true, widgetWeather: true, widgetBattery: true, widgetDate: false, widgetNotifs: true, mediaArtBackground: false, notifPrivacy: "count",
        passwordStyle: "pill", showProfile: true, greeting: true, quickToggles: true } },
    { id: "calm", name: "Calm", about: "Soft digital clock, strong blur", values: {
        layout: "centred", clockStyle: "digital", clockFont: "auto", clockScale: 1, clockColor: "onSurface", clockPosition: "centre", showSeconds: false, showDate: true,
        enterAnim: "blur", unlockAnim: "dissolve", bgSource: "wallpaper", bgBlur: 0.8, bgDim: 0.45, bgGrain: 0.06,
        widgetMedia: true, widgetWeather: true, widgetBattery: true, widgetDate: false, widgetNotifs: true, mediaArtBackground: false, notifPrivacy: "count",
        passwordStyle: "underline", showProfile: true, greeting: true, quickToggles: false } },
    { id: "poster", name: "Poster", about: "Huge type, little else", values: {
        layout: "centred", clockStyle: "posterSolid", clockFont: "auto", clockScale: 1, clockColor: "onSurface", clockPosition: "centre", showSeconds: false, showDate: true,
        enterAnim: "blur", unlockAnim: "zoom", bgSource: "wallpaper", bgBlur: 0.35, bgDim: 0.5, bgGrain: 0.05,
        widgetMedia: false, widgetWeather: false, widgetBattery: true, widgetDate: false, widgetNotifs: false, mediaArtBackground: false, notifPrivacy: "hidden",
        passwordStyle: "dots", showProfile: false, greeting: false, quickToggles: false } },
    { id: "minimal", name: "Minimal", about: "An analog face on the plain theme colour", values: {
        layout: "centred", clockStyle: "analogMinimal", clockFont: "auto", clockScale: 0.9, clockColor: "onSurface", clockPosition: "centre", showSeconds: false, showDate: false,
        enterAnim: "fade", unlockAnim: "dissolve", bgSource: "colour", bgBlur: 0.5, bgDim: 0.3, bgGrain: 0.08,
        widgetMedia: false, widgetWeather: false, widgetBattery: false, widgetDate: false, widgetNotifs: false, mediaArtBackground: false, notifPrivacy: "hidden",
        passwordStyle: "dots", showProfile: false, greeting: false, quickToggles: false } },
    { id: "info", name: "Info", about: "Everything at a glance", values: {
        layout: "centred", clockStyle: "stacked", clockFont: "auto", clockScale: 0.8, clockColor: "onSurface", clockPosition: "topLeft", showSeconds: false, showDate: true,
        enterAnim: "blur", unlockAnim: "slide", bgSource: "wallpaper", bgBlur: 0.5, bgDim: 0.5, bgGrain: 0.04,
        widgetMedia: true, widgetWeather: true, widgetBattery: true, widgetDate: true, widgetNotifs: true, mediaArtBackground: true, notifPrivacy: "previews",
        passwordStyle: "pill", showProfile: true, greeting: true, quickToggles: true } }
];

// The part of the current lock settings that a preset covers.
function capture(lock) {
    const out = {};
    for (const k of KEYS) if (lock[k] !== undefined) out[k] = lock[k];
    return out;
}

// Keep only known keys whose value has the same kind as the current setting (`current` = the lock settings object).
function sanitise(values, current) {
    const out = {};
    if (!values || typeof values !== "object") return out;
    for (const k of KEYS) {
        if (!(k in values) || current[k] === undefined) continue;
        if (typeof values[k] === typeof current[k] && values[k] !== null) out[k] = values[k];
    }
    return out;
}

function toJson(name, values) { return JSON.stringify({ wernixLockPreset: 1, name, values }, null, 2); }

// Reads text from outside. Returns { ok, name, values } or { ok: false, error }.
function parse(text, current) {
    let j;
    try { j = JSON.parse(text); } catch (e) { return { ok: false, error: "That is not valid JSON." }; }
    if (!j || j.wernixLockPreset !== 1 || typeof j.values !== "object") return { ok: false, error: "That is not a Wernix lock preset." };
    const values = sanitise(j.values, current);
    if (!Object.keys(values).length) return { ok: false, error: "The preset has no settings this version knows." };
    return { ok: true, name: String(j.name || "Imported").slice(0, 40), values };
}

function find(id, custom) { return BUILTIN.concat(custom || []).find(p => p.id === id) ?? null; }
function slug(name) { return name.toLowerCase().replace(/[^a-z0-9]+/g, "-").replace(/^-|-$/g, "").slice(0, 24).replace(/-+$/, "") || "preset"; }
