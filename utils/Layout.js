// The two layouts of the shell and what differs between them. "ricer" is the rail shell, "beginner" the taskbar one.
.pragma library

var list = [
    { value: "ricer", label: "Ricer's Dream", note: "The rail on the side, a drawer for panels, everything to customise." },
    { value: "beginner", label: "Beginner Friendly", note: "A taskbar at the bottom with a Start menu, and simpler settings." }
];

function current(value) { return value === "beginner" ? "beginner" : "ricer"; }

// What the Start menu lists of a search: everything but the session actions, which the launcher makes you hold.
function startResults(results) { return results.filter(r => r.kind !== "action"); }

// The tiles of the Beginner settings home. A page that is in none of them goes to Advanced, so a new page is never lost.
var tiles = [
    { name: "Personalisation", icon: "palette", pages: ["WallpaperStyle", "ThemeCenter", "Fonts"] },
    { name: "Network and internet", icon: "wifi", pages: ["Network"] },
    { name: "Bluetooth and devices", icon: "bluetooth", pages: ["Bluetooth", "PhonePage"] },
    { name: "Sound", icon: "volume_up", pages: ["Audio"] },
    { name: "Screen", icon: "monitor", pages: ["Display"] },
    { name: "Power and battery", icon: "battery_full", pages: ["Power", "PbdPage"] },
    { name: "Apps", icon: "apps", pages: ["LauncherPage", "NotificationsPage"] },
    { name: "Time and language", icon: "globe", pages: ["Region"] },
    { name: "Privacy and lock", icon: "lock", pages: ["LockStudio"] },
    { name: "About", icon: "info", pages: ["About"] }
];

function groups(pageFiles) {
    var listed = [].concat.apply([], tiles.map(t => t.pages));
    return tiles.concat({ name: "Advanced settings", icon: "tune", pages: pageFiles.filter(f => !listed.includes(f)) })
        .map(t => ({ name: t.name, icon: t.icon, pages: t.pages.filter(f => pageFiles.includes(f)) }))
        .filter(t => t.pages.length > 0);
}

// The settings that mean something in this layout: the rail, dock and top button are Ricer's, the taskbar is Beginner's.
function visible(entries, layout) {
    var beginner = current(layout) === "beginner";
    return entries.filter(e => beginner ? e.sub !== "pages/BarPage.qml" && e.sub !== "pages/DockPage.qml" && e.id !== "bar.topButton"
                                        : !e.id.startsWith("beginner."));
}

// The welcome tour: the bar step styles the rail, which the taskbar layout does not have.
function steps(all, layout) { return current(layout) === "beginner" ? all.filter(s => s.file !== "StepBar") : all; }

// Where the taskbar's apps stand after a turn of the wheel: one notch (120) is one icon (44 px), and it stops at the ends.
function scrolled(x, delta, content, view) {
    return Math.max(0, Math.min(Math.max(0, content - view), x - delta / 120 * 44));
}
