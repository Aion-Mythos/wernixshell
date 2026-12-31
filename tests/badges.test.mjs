// Run: node tests/badges.test.mjs
import { readFileSync, writeFileSync, mkdtempSync } from "node:fs";
import { tmpdir } from "node:os";
const d = mkdtempSync(tmpdir() + "/w-"), p = d + "/m.mjs";
writeFileSync(p, readFileSync("utils/Badges.js", "utf8").replace(/^\.pragma.*$/m, "") + "\nexport { index, appOf, counts, label, heard, spoken }");
const B = await import(p);
const is = (got, want, m) => { if (JSON.stringify(got) !== JSON.stringify(want)) throw new Error(`FAIL ${m}: ${JSON.stringify(got)}, not ${JSON.stringify(want)}`); };

// Desktop entries as the Arch packages, Flathub and the AUR ship them.
const app = (id, name, startupClass, icon) => ({ id, name, startupClass, icon });
const apps = [
    app("discord", "Discord", "discord", "discord"), app("firefox", "Firefox", "firefox", "firefox"),
    app("org.telegram.desktop", "Telegram", "org.telegram.desktop", "org.telegram.desktop"),
    app("org.mozilla.Thunderbird", "Thunderbird", "thunderbird", "org.mozilla.Thunderbird"),
    app("spotify-launcher", "Spotify", "spotify", "spotify-launcher"), app("google-chrome", "Google Chrome", "Google-chrome", "google-chrome"),
    app("code-oss", "Code - OSS", "code-oss", "com.visualstudio.code.oss"), app("org.gnome.Nautilus", "Files", "", "org.gnome.Nautilus"),
    app("signal-desktop", "Signal", "Signal", "signal-desktop"), app("com.slack.Slack", "Slack", "Slack", "com.slack.Slack"),
    app("chrome-abc-Default", "WhatsApp Web", "crx_abc", "chrome-abc-Default"), app("steam", "Steam", "", "steam"),
    app("steam-game", "Portal 2", "steam_app_620", "steam_icon_620"), app("org.wernix.desktop", "Wernix", "", "")
];
const of = (desktopEntry, appName, appIcon = "", list = apps) => B.appOf({ desktopEntry, appName, appIcon }, B.index(list));

is(of("discord", "Discord"), "discord", "the hint");
is(of("firefox", "Firefox"), "firefox", "Firefox");
is(of("Firefox", "Firefox"), "firefox", "the hint in another case");
is(of("org.telegram.desktop", "Telegram Desktop"), "org.telegram.desktop", "Telegram: the hint ends in .desktop itself");
is(of("org.telegram.desktop.desktop", ""), "org.telegram.desktop", "the hint as a file name");
is(of("/usr/share/applications/firefox.desktop", ""), "firefox", "the hint as a path");
is(of("thunderbird", "Thunderbird"), "org.mozilla.Thunderbird", "a hint that is the window class");
is(of("nautilus", ""), "org.gnome.Nautilus", "a hint that is the last part of the id");
is(of("com.discordapp.Discord", "Discord"), "discord", "a Flatpak hint for the packaged app");
is(of("", "Telegram Desktop"), "", "Telegram's own name alone is not enough");
is(of("", "Telegram Desktop", "org.telegram.desktop"), "org.telegram.desktop", "but with its icon it is");
is(of("", "Thunderbird"), "org.mozilla.Thunderbird", "the name");
is(of("", "Spotify"), "spotify-launcher", "Spotify without a hint");
is(of("spotify", "Spotify"), "spotify-launcher", "Spotify's hint is its window class");
is(of("", "google-chrome"), "google-chrome", "the id as name");
is(of("", "GOOGLE CHROME"), "google-chrome", "case and spaces");
is(of("chrome-abc-Default", "Google Chrome"), "chrome-abc-Default", "a web app is not the browser");
is(of("chrome-gone-Default", "WhatsApp"), "", "a web app that is not installed");

const gnome = [app("org.gnome.Settings", "Settings", "", ""), app("org.gnome.Calendar", "Calendar", "", "")];
is(of("com.system76.Settings", "Settings", "", gnome), "", "the settings of another desktop");
is(of("org.kde.Calendar", "", "", gnome), "", "the calendar of another desktop");
is(of("org.gnome.settings", "", "", gnome), "org.gnome.Settings", "the same maker");
is(of("Settings", "", "", gnome), "org.gnome.Settings", "a bare name");

is(of("", "notify-send"), "", "notify-send says nothing");
is(of("", "notify-send", "firefox"), "", "an icon alone proves nothing");
is(of("", "Firefox Sync Backup", "discord"), "", "an icon with another name");
is(of("", ""), "", "empty");
is(of(undefined, undefined, undefined), "", "an old record, saved without them");
is(of("desktop", "desktop"), "", "a word that is in many ids");
is(of("", "Port"), "", "a part of a name");
is(of("", "Files", "", [...apps, app("pcmanfm", "Files", "", "")]), "", "two apps of one name: none");
is(of("firefox", "Firefox", "", [...apps, app("firefox-work", "Firefox", "firefox", "firefox")]), "firefox", "the id decides between two of one name");
is(of("pbd-agent", "Files"), "", "a hint that names something else wins over the name");
is(of("constructor", "__proto__"), "", "names of object members");

const note = (desktopEntry, appName) => ({ desktopEntry, appName, appIcon: "" });
const notes = [note("discord", "Discord"), note("discord", "Discord"), note("", "Spotify"), note("", "notify-send")];
is(B.counts(notes, B.index(apps), {}), { discord: 2, "spotify-launcher": 1 }, "per app");
is(B.counts([], B.index(apps), {}), {}, "nothing unread");
is([0, 1, 9, 10, 30].map(B.label), ["", "1", "9", "9+", "9+"], "label");
is([0, 1, 30].map(n => B.spoken("Discord", n)), ["Discord", "Discord, 1 notification", "Discord, 30 notifications"], "spoken");

// What the apps say themselves, as busctl prints it.
const update = (uri, props, sender = ":1.5") => JSON.stringify({ type: "signal", sender, interface: "com.canonical.Unity.LauncherEntry", member: "Update",
    payload: { type: "sa{sv}", data: [uri, Object.fromEntries(Object.entries(props).map(([k, v]) => [k, { type: "x", data: v }]))] } });
const gone = name => JSON.stringify({ type: "signal", sender: "org.freedesktop.DBus", interface: "org.freedesktop.DBus", member: "NameOwnerChanged", payload: { type: "sss", data: [name, name, ""] } });
const tg = "application://org.telegram.desktop.desktop", dc = "application://discord.desktop";
const hear = (...lines) => lines.reduce((said, l) => B.heard(said, l), {});
const shown = (n, ...lines) => B.counts(n, B.index(apps), hear(...lines));
is(shown([], update(tg, { count: 7, "count-visible": true })), { "org.telegram.desktop": 7 }, "the app's own count");
is(shown(notes, update(dc, { count: 5, "count-visible": true })), { discord: 5, "spotify-launcher": 1 }, "it wins over the notifications");
is(shown(notes, update(dc, { count: 5, "count-visible": true }), update(dc, { count: 0, "count-visible": false })), { "spotify-launcher": 1 }, "read on the phone");
is(shown(notes, update(dc, { count: 0, "count-visible": false })), { discord: 2, "spotify-launcher": 1 }, "an app that never showed a count does not hide its notifications");
is(shown([], update(dc, { count: 5, "count-visible": true }), update(dc, { count: 6 })), { discord: 6 }, "an update says only what changed");
is(shown([], update(dc, { count: 5, "count-visible": true }), update(dc, { progress: 0.5, "progress-visible": true })), { discord: 5 }, "a progress bar changes nothing");
is(shown([], update(dc, { count: 5, "count-visible": true }), gone(":1.9")), { discord: 5 }, "another program quits");
is(shown(notes, update(dc, { count: 5, "count-visible": true }), gone(":1.5")), { discord: 2, "spotify-launcher": 1 }, "the app quits: its notifications count again");
is(shown([], update("application://nothing.desktop", { count: 5, "count-visible": true })), {}, "an app that is not installed");
for (const bad of ["", "{", "null", "7", "[]", "{}", gone(null), update(tg, { count: -4, "count-visible": true }), update(tg, { count: "9", "count-visible": true }), update(tg, { count: 1e400, "count-visible": true }),
    update(5, { count: 3, "count-visible": true }), update("discord", { count: 3, "count-visible": true }), JSON.stringify({ member: "Update", payload: { data: [tg, null] } }), JSON.stringify({ member: "Update", sender: ":1.2", payload: { data: [tg, { count: null }] } })])
    is(shown([], bad), {}, "garbage " + bad);
let said = {};
for (let i = 0; i < 500; i++) said = B.heard(said, update("application://x" + i, { count: 1, "count-visible": true }));
if (Object.keys(said).length > 100) throw new Error("FAIL a flood is kept small");
const same = hear(update(dc, { count: 5, "count-visible": true }));
if (B.heard(same, gone(":1.9")) !== same) throw new Error("FAIL nothing changed: the same object, so nothing is worked out again");
// Many apps and many reports are nothing to wait for (this took seconds once).
const many = B.index(Array.from({ length: 300 }, (_, i) => app("org.x" + i + ".App" + i, "App " + i, "app" + i, "")));
const t0 = performance.now();
for (let i = 0; i < 100; i++) B.counts(Array.from({ length: 50 }, () => note("", "notify-send")), many, said);
if (performance.now() - t0 > 1000) throw new Error("FAIL slow: " + (performance.now() - t0));
console.log("badges ok");
