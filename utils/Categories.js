// Turns the freedesktop categories of a .desktop file (Development, Network, AudioVideo, ...) into the few filter
// chips the launcher shows. An app can belong to several chips.
.pragma library

const MAP = {
    Development: "Development", IDE: "Development",
    Network: "Internet", WebBrowser: "Internet", Email: "Internet", Chat: "Internet", InstantMessaging: "Internet",
    AudioVideo: "Media", Audio: "Media", Video: "Media", Player: "Media", Music: "Media",
    Game: "Games",
    Graphics: "Graphics",
    Office: "Office",
    System: "System", Settings: "System", Monitor: "System", PackageManager: "System",
    Utility: "Utilities", Accessories: "Utilities", TextEditor: "Utilities", Archiving: "Utilities",
    Education: "Education", Science: "Education"
};
const ORDER = ["Development", "Internet", "Media", "Games", "Graphics", "Office", "System", "Utilities", "Education", "Other"];

// The chips one app belongs to; "Other" when none of its categories is known.
function chipsFor(categories) {
    const out = new Set();
    for (const c of categories || []) if (MAP[c]) out.add(MAP[c]);
    return out.size ? [...out] : ["Other"];
}

// The chips that at least one of the apps belongs to, in a fixed order.
function present(entries) {
    const seen = new Set();
    for (const e of entries) for (const c of chipsFor(e.categories)) seen.add(c);
    return ORDER.filter(c => seen.has(c));
}
