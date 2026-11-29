// The keybinds cheat sheet: your Hyprland shortcuts, read from ~/.config/hypr/variables.lua, in a searchable glass
// panel grouped by the section headings in that file, plus the keys you can bind for Wernix Shell itself.
//   qs -c wernixshell ipc call keybinds toggle      or      hl.bind("SUPER + F1", hl.dsp.global("wernixshell:keybinds"))
import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Wayland
import qs.components
import qs.services
import "../../utils/Keybinds.js" as Keybinds

Scope {
    id: sheet
    property var binds: []
    property string query: ""
    // What you can bind for this shell (the key is yours to choose in hyprland.lua).
    readonly property var shell: [
        { section: "Wernix Shell (bind these yourself)", title: "Launcher", combos: [["wernixshell:launcher"]] },
        { section: "Wernix Shell (bind these yourself)", title: "Dashboard", combos: [["wernixshell:dashboard"]] },
        { section: "Wernix Shell (bind these yourself)", title: "Clipboard history", combos: [["wernixshell:clipboard"]] },
        { section: "Wernix Shell (bind these yourself)", title: "Session menu", combos: [["wernixshell:session"]] },
        { section: "Wernix Shell (bind these yourself)", title: "Lock screen", combos: [["wernixshell:lock"]] },
        { section: "Wernix Shell (bind these yourself)", title: "Keybinds sheet", combos: [["wernixshell:keybinds"]] }
    ]
    readonly property var all: binds.concat(shell)
    readonly property var matching: all.filter(b => sheet.query === "" || (b.title + " " + b.combos.map(c => c.join(" ")).join(" ")).toLowerCase().includes(sheet.query.toLowerCase()))
    // The sections in order, each with its entries.
    readonly property var groups: {
        const order = [], map = {};
        for (const b of matching) { if (!map[b.section]) { map[b.section] = []; order.push(b.section); } map[b.section].push(b); }
        return order.map(s => ({ name: s, items: map[s] }));
    }

    GlobalShortcut { appid: "wernixshell"; name: "keybinds"; description: "Show the keybinds cheat sheet"; onPressed: KeybindsState.toggle() }
    IpcHandler { target: "keybinds"; function toggle(): void { KeybindsState.toggle(); } }

    FileView {
        id: file
        path: Paths.home + "/.config/hypr/variables.lua"
        printErrors: false
        onLoaded: sheet.binds = Keybinds.parse(text())
    }
    Connections { target: KeybindsState; function onOpenChanged() { if (KeybindsState.open) { sheet.query = ""; file.reload(); } } }

    Variants {
        model: Quickshell.screens
        PanelWindow {
            required property var modelData
            screen: modelData
            visible: (KeybindsState.open || panel.opacity > 0) && (Hyprland.focusedMonitor?.name ?? modelData.name) === modelData.name
            anchors { top: true; bottom: true; left: true; right: true }
            color: "transparent"
            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.namespace: "wernixshell-launcher"
            WlrLayershell.keyboardFocus: KeybindsState.open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

            Rectangle { anchors.fill: parent; color: Qt.alpha(Theme.background, 0.5); opacity: KeybindsState.open ? 1 : 0
                        Behavior on opacity { NumberAnimation { duration: Theme.dur(150) } } }
            MouseArea { anchors.fill: parent; enabled: KeybindsState.open; onClicked: KeybindsState.open = false }
            Shortcut { sequence: "Escape"; enabled: KeybindsState.open; onActivated: KeybindsState.open = false }

            Glass {
                id: panel
                anchors.centerIn: parent
                width: Math.min(parent.width - 120, 1000); height: parent.height - 140
                radius: Theme.radius(32); tone: Theme.background; glassLevel: 0.92
                opacity: KeybindsState.open ? 1 : 0
                scale: KeybindsState.open ? 1 : 0.97
                Behavior on opacity { NumberAnimation { duration: Theme.dur(150); easing.type: Easing.OutCubic } }
                Behavior on scale { NumberAnimation { duration: Theme.dur(170); easing.type: Easing.OutCubic } }
                MouseArea { anchors.fill: parent }

                Row {
                    id: head
                    x: 28; y: 22; width: parent.width - 56; spacing: 14
                    Label { anchors.verticalCenter: parent.verticalCenter; text: "Keyboard shortcuts"; font.family: Theme.fontSerif; font.pixelSize: 34; width: 360 }
                    TextBox {
                        id: search
                        anchors.verticalCenter: parent.verticalCenter
                        width: parent.width - 360 - 14
                        onTextChanged: sheet.query = text
                        Connections { target: KeybindsState; function onOpenChanged() { if (KeybindsState.open) { search.text = ""; search.focusInput(); } } }
                    }
                }
                Flickable {
                    anchors { left: parent.left; right: parent.right; top: head.bottom; bottom: parent.bottom; margins: 28; topMargin: 18 }
                    contentWidth: width; contentHeight: groupsColumn.height
                    clip: true
                    boundsBehavior: Flickable.StopAtBounds
                    Column {
                        id: groupsColumn
                        width: parent.width; spacing: 22
                        Repeater {
                            model: sheet.groups
                            Column {
                                id: group
                                required property var modelData
                                width: groupsColumn.width; spacing: 10
                                Label { text: group.modelData.name; font.family: Theme.fontHeading; font.weight: Font.DemiBold; font.pixelSize: 17; color: Theme.accent }
                                Flow {
                                    width: parent.width; spacing: 8
                                    Repeater {
                                        model: group.modelData.items
                                        Glass {
                                            id: entry
                                            required property var modelData
                                            width: (group.width - 8) / 2; height: 50
                                            radius: Theme.radius(18); glassLevel: 0.7
                                            Label { x: 16; width: parent.width - keysRow.width - 40; anchors.verticalCenter: parent.verticalCenter; text: entry.modelData.title; elide: Text.ElideRight; font.pixelSize: 14 }
                                            Row {
                                                id: keysRow
                                                anchors { right: parent.right; rightMargin: 12; verticalCenter: parent.verticalCenter }
                                                spacing: 8
                                                Repeater {
                                                    model: entry.modelData.combos.slice(0, 1)
                                                    Row {
                                                        required property var modelData
                                                        spacing: 3
                                                        Repeater {
                                                            model: parent.modelData
                                                            Rectangle {
                                                                required property string modelData
                                                                height: 26; width: Math.max(26, cap.implicitWidth + 14); radius: 8
                                                                color: Theme.surfaceHigh
                                                                border { width: 1; color: Qt.alpha(Theme.text, 0.12) }
                                                                Label { id: cap; anchors.centerIn: parent; text: parent.modelData; font.family: Theme.fontMono; font.pixelSize: 11 }
                                                            }
                                                        }
                                                    }
                                                }
                                            }
                                        }
                                    }
                                }
                            }
                        }
                        Label { visible: sheet.matching.length === 0; text: "No shortcuts match."; color: Theme.textDim; font.pixelSize: 15 }
                    }
                }
            }
        }
    }
}
