// The keyboard shortcuts drawer: your Hyprland shortcuts, read from ~/.config/hypr/variables.lua, in two columns of plain
// English names with the keys as blocks at the right, plus the keys you can bind for Wernix Shell itself. Search by a word or by keys.
//   qs -c wernixshell ipc call keybinds toggle      or      hl.bind("SUPER + F1", hl.dsp.global("wernixshell:keybinds"))
import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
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
        { section: "Wernix Shell (bind these yourself)", title: "Your day and tasks", combos: [["wernixshell:today"]] },
        { section: "Wernix Shell (bind these yourself)", title: "Clipboard history", combos: [["wernixshell:clipboard"]] },
        { section: "Wernix Shell (bind these yourself)", title: "Session menu", combos: [["wernixshell:session"]] },
        { section: "Wernix Shell (bind these yourself)", title: "Workspace overview", combos: [["wernixshell:overview"]] },
        { section: "Wernix Shell (bind these yourself)", title: "Window switcher", combos: [["wernixshell:switcher"]] },
        { section: "Wernix Shell (bind these yourself)", title: "Window switcher, backwards", combos: [["wernixshell:switcherBack"]] },
        { section: "Wernix Shell (bind these yourself)", title: "Window switcher, letting go of Alt", combos: [["wernixshell:switcherRelease"]] },
        { section: "Wernix Shell (bind these yourself)", title: "Snap layouts", combos: [["wernixshell:snap"]] },
        { section: "Wernix Shell (bind these yourself)", title: "Snap by dragging", combos: [["wernixshell:snapDrag"]] },
        { section: "Wernix Shell (bind these yourself)", title: "Capture menu", combos: [["wernixshell:capture"]] },
        { section: "Wernix Shell (bind these yourself)", title: "Copy text from the screen", combos: [["wernixshell:captureText"]] },
        { section: "Wernix Shell (bind these yourself)", title: "Lock screen", combos: [["wernixshell:lock"]] },
        { section: "Wernix Shell (bind these yourself)", title: "Keybinds sheet", combos: [["wernixshell:keybinds"]] }
    ]
    readonly property var all: binds.concat(shell)
    readonly property var matching: all.filter(b => Keybinds.matches(b, sheet.query))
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
        DrawerWindow {
            id: win
            readonly property int columnCount: 2
            readonly property int gap: 40
            name: "keybinds"; title: "Shortcuts"; open: KeybindsState.open; drawerWidth: 1000
            onCloseRequested: KeybindsState.open = false
            corner: TextBox {
                id: search
                width: 340
                placeholder: "Search a name or keys, like super f"
                onTextChanged: sheet.query = text
                Connections { target: KeybindsState; function onOpenChanged() { if (KeybindsState.open) { search.text = ""; search.focusInput(); } } }
            }
            // The rows grow (or shrink) so the longer column fills the height of the page.
            readonly property var split: Keybinds.columns(sheet.groups, columnCount)
            readonly property int rowLoad: Math.max(1, ...split.map(groups => groups.reduce((n, g) => n + g.items.length + 2, 0)))
            Flickable {
                id: page
                anchors.fill: parent
                contentWidth: width; contentHeight: columnsRow.height
                clip: true
                boundsBehavior: Flickable.StopAtBounds
                Row {
                    id: columnsRow
                    width: parent.width; spacing: win.gap
                    Repeater {
                        model: win.columnCount
                        Column {
                            id: column
                            required property int index
                            readonly property var groupsHere: win.split[index]
                            width: (columnsRow.width - win.gap * (win.columnCount - 1)) / win.columnCount
                            spacing: 24
                            Repeater {
                                model: column.groupsHere
                                Column {
                                    id: group
                                    required property var modelData
                                    width: column.width
                                    Label { text: group.modelData.name; font.family: Theme.fontTitle; font.pixelSize: 18; width: group.width; elide: Text.ElideRight }
                                    Rectangle { width: group.width; height: 4; color: Theme.accent }
                                    Item { width: 1; height: 6 }
                                    Repeater {
                                        model: group.modelData.items
                                        Item {
                                            id: entry
                                            required property var modelData
                                            width: group.width; height: Math.max(34, Math.min(48, Math.floor(page.height / win.rowLoad)))
                                            Label {
                                                anchors { left: parent.left; right: keysRow.left; rightMargin: 12; verticalCenter: parent.verticalCenter }
                                                text: entry.modelData.title; elide: Text.ElideRight; font.pixelSize: 15
                                                wrapMode: Text.Wrap; maximumLineCount: 2; lineHeight: 1
                                            }
                                            Row {
                                                id: keysRow
                                                anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                                                spacing: 4
                                                Repeater {
                                                    model: entry.modelData.combos[0]
                                                    KeyCap { required property string modelData; text: modelData }
                                                }
                                            }
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
                Label {
                    anchors { left: parent.left; right: parent.right; top: parent.top; topMargin: 40 }
                    visible: sheet.matching.length === 0
                    horizontalAlignment: Text.AlignHCenter
                    color: Theme.textDim; font.pixelSize: 15
                    text: sheet.query === "" ? "No shortcuts found." : "Nothing matches \"" + sheet.query + "\"."
                }
            }
        }
    }
}
