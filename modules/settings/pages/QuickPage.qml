// Quick: the Alt+Space search popup. Which sources it searches (a sub-page), the web engine, the terminal for ">"
// commands, the preview pane, the state of the wernixd file-search daemon, and the keys that open it.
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
    // The daemon is only polled while this page is on screen.
    Component.onCompleted: Wernixd.ref()
    Component.onDestruction: Wernixd.unref()

    readonly property var daemon: Wernixd.status
    function count(n, noun) { return n.toLocaleString(Qt.locale(), "f", 0) + " " + noun + (n === 1 ? "" : "s"); }

    SectionHeader { text: "Search" }
    RowGroup {
        NavRow {
            settingId: "quick.sources"
            label: "Sources"; subtext: "What Quick searches, and in which order."
            value: Settings.quick.sources.length + " on"
            page: "pages/QuickSources.qml"
        }
        SelectRow {
            settingPath: "quick.engine"
            settingId: "quick.engine"
            label: "Web search"; subtext: "Used by “Search the web for…”."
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
            label: "Terminal for commands"; subtext: "Runs what you type after >. “auto” finds one."
            text: Settings.quick.terminal
            onAccepted: t => { const v = t.trim() === "" ? "auto" : t.trim(); if (v !== Settings.quick.terminal) Settings.set("quick", "terminal", v); }
        }
    }

    SectionHeader { text: "Look" }
    RowGroup {
        ToggleRow {
            settingPath: "quick.preview"
            settingId: "quick.preview"
            text: "Preview pane"; subtext: "A closer look at the selected result, when the screen is wide."
            checked: Settings.quick.preview
            onToggled: v => Settings.set("quick", "preview", v)
        }
        ToggleRow {
            settingPath: "quick.timing"
            settingId: "quick.timing"
            text: "Show search time"; subtext: "How long the file search took, at the bottom."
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

    SectionHeader { text: "Shortcuts"; description: "Bind these in hyprland.lua; see docs/quick.md." }
    RowGroup {
        InfoRow { settingId: "quick.keybind"; label: "Open Quick"; subtext: "wernixshell:quick"; value: "Alt + Space" }
        InfoRow { label: "App launcher"; subtext: "wernixshell:launcher, a release bind on Super"; value: "Tap Super" }
        InfoRow { label: "From a terminal"; subtext: "qs -c wernixshell ipc call quick toggle" }
    }
}
