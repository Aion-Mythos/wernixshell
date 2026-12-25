// Quick: the Alt+Space search bar. Which sources it searches (on or off), the web engine, the terminal for ">" commands,
// the state of the wernixd file-search daemon, the prefixes and the keys that open it.
import QtQuick
import qs.components
import qs.config
import qs.modules.settings
import qs.modules.settings.rows
import qs.services
import "../../../utils/QuickSources.js" as Sources

PageBase {
    id: page
    title: "Quick"
    // The daemon is only polled while this page is on screen. (Settings keeps the page loaded after closing.)
    property bool holdingDaemon: false
    function holdDaemon(on) {
        if (on === holdingDaemon) return;
        holdingDaemon = on;
        if (on) Wernixd.ref(); else Wernixd.unref();
    }
    Connections { target: SettingsState; function onOpenChanged() { page.holdDaemon(SettingsState.open); } }
    Component.onCompleted: holdDaemon(SettingsState.open)
    Component.onDestruction: holdDaemon(false)

    readonly property var daemon: Wernixd.status
    function setSource(id, on) {
        const known = Settings.quick.sources.filter(x => Sources.byId(x) !== null && x !== id);
        Settings.set("quick", "sources", on ? [...known, id] : known);
    }
    function count(n, noun) { return n.toLocaleString(Qt.locale(), "f", 0) + " " + noun + (n === 1 ? "" : "s"); }

    SectionHeader { text: "Sources"; description: "What Quick looks through. Everything is ranked together, best match first. Apps are not here: they belong to the launcher." }
    RowGroup {
        Repeater {
            model: Sources.all
            ToggleRow {
                required property var modelData
                required property int index
                settingId: index === 0 ? "quick.sources" : ""
                text: modelData.name; subtext: modelData.about
                checked: Settings.quick.on(modelData.id)
                onToggled: v => page.setSource(modelData.id, v)
            }
        }
    }

    SectionHeader { text: "Search" }
    RowGroup {
        SelectRow {
            settingPath: "quick.engine"
            settingId: "quick.engine"
            label: "Web search"; subtext: "Used by the last row, “Search the web for…”."
            options: Sources.engines.map(e => ({ value: e.value, label: e.label }))
            current: Settings.quick.engine
            onPicked: v => Settings.set("quick", "engine", v)
        }
        TextFieldRow {
            visible: Settings.quick.engine === "custom"
            settingPath: "quick.customEngine"
            settingId: "quick.customEngine"
            label: "Search address"; subtext: "%s becomes what you typed."
            text: Settings.quick.customEngine
            onAccepted: t => { if (t !== Settings.quick.customEngine) Settings.set("quick", "customEngine", t); }
        }
        TextFieldRow {
            settingPath: "quick.terminal"
            settingId: "quick.terminal"
            label: "Terminal for commands"; subtext: "For what you type after > and for terminal apps. “auto” finds one."
            text: Settings.quick.terminal
            onAccepted: t => { const v = t.trim() === "" ? "auto" : t.trim(); if (v !== Settings.quick.terminal) Settings.set("quick", "terminal", v); }
        }
        ToggleRow {
            settingPath: "quick.timing"
            settingId: "quick.timing"
            text: "Show search time"; subtext: "A tiny “0.9 ms · 1,234 files” at the right of the search line while files show."
            checked: Settings.quick.timing
            onToggled: v => Settings.set("quick", "timing", v)
        }
    }

    SectionHeader { text: "File search"; description: "Files and folders come from wernixd, a small background program that keeps an index of your files." }
    RowGroup {
        footer: Wernixd.connected ? "" : "wernixd is not running. Install it, then start it with: systemctl --user enable --now wernixd"
        InfoRow {
            settingId: "quick.status"
            label: "wernixd"
            subtext: Wernixd.connected ? (page.daemon?.indexing ? "Reading your files…" : "Ready") : "Not running"
            value: Wernixd.connected ? "Running" : "Off"
        }
        InfoRow {
            visible: Wernixd.connected && page.daemon !== null
            label: "Indexed"; subtext: "Files and folders it can find."
            value: page.daemon ? page.count(page.daemon.files, "file") + ", " + page.count(page.daemon.dirs, "folder") : ""
        }
        InfoRow {
            visible: Wernixd.connected && page.daemon !== null && page.daemon.version !== ""
            label: "Version"
            value: page.daemon?.version ?? ""
        }
        ActionRow {
            settingId: "quick.reindex"
            label: "Reindex"; subtext: Wernixd.connected ? (Wernixd.reindexError !== "" ? "This version of wernixd cannot reindex on request (" + Wernixd.reindexError + ")." : "Read all your files again.") : "Start wernixd first."
            buttonText: "Reindex"
            onActivated: Wernixd.reindex()
        }
    }

    SectionHeader { text: "Prefixes"; description: "A prefix at the start narrows Quick to one source. Everything else needs none." }
    RowGroup {
        InfoRow { label: "Command"; subtext: "Runs in your terminal; risky ones ask for a second Enter."; value: ">  htop" }
        InfoRow { label: "Web"; subtext: "Only the web search."; value: "?  cats" }
        InfoRow { label: "Emoji"; subtext: "Only emoji; Enter copies one."; value: ":  fire" }
        InfoRow { label: "Calculator and units"; subtext: "No prefix: 12*7+3, 20% of 150, 5 km in mi, 70f to c."; value: "12*7" }
    }

    SectionHeader { text: "Shortcuts"; description: "Bind these in hyprland.lua; see docs/quick.md." }
    RowGroup {
        InfoRow { settingId: "quick.keybind"; label: "Open Quick"; subtext: "wernixshell:quick"; value: "Alt + Space" }
        InfoRow { label: "On a result"; subtext: "Up and Down move, Enter runs, Tab moves through the row's buttons, Esc closes."; value: "Tab" }
        InfoRow { label: "App launcher"; subtext: "wernixshell:launcher, a release bind on Super"; value: "Tap Super" }
        InfoRow { label: "From a terminal"; subtext: "qs -c wernixshell ipc call quick toggle" }
    }
}
