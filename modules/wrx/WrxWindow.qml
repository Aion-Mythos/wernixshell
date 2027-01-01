// The Packages window, a front for wrx: search, install, remove, update and snapshots.
//   qs -c wernixshell ipc call wrx toggle      or      hl.bind("SUPER + P", hl.dsp.global("wernixshell:packages"))
import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import qs.components
import qs.services

Scope {
    GlobalShortcut { appid: "wernixshell"; name: "packages"; description: "Open the Packages window"; onPressed: WrxState.toggle() }
    IpcHandler { target: "wrx"; function toggle(): void { WrxState.toggle(); } }

    FloatingWindow {
        id: win
        visible: WrxState.open
        onVisibleChanged: WrxState.open = visible
        title: "Wernix Packages"
        implicitWidth: 760; implicitHeight: 640
        color: Theme.panel

        property string tab: "apps"
        readonly property bool ready: WrxState.problem === "" && !WrxState.busy

        Column {
            id: top
            anchors { left: parent.left; right: parent.right; top: parent.top; margins: 16 }
            spacing: 12

            Row {
                spacing: 12
                Segmented {
                    options: [{ value: "apps", label: "Apps" }, { value: "snaps", label: "Snapshots" }]
                    current: win.tab
                    onPicked: value => win.tab = value
                }
                WrxButton { label: "Update everything"; enabled: win.ready; onDone: WrxState.update() }
                WrxButton { label: "Close"; onDone: WrxState.open = false }
            }
            Label { width: parent.width; visible: text !== ""; wrapMode: Text.Wrap; text: WrxState.problem || WrxState.status }

            Row {
                visible: win.tab === "apps"
                spacing: 8
                TextBox {
                    id: query
                    width: 420; placeholder: "Search for an app, then press Enter"
                    onEntered: text => WrxState.search(text)
                }
                WrxButton { label: WrxState.searching ? "Searching…" : "Search"; enabled: !WrxState.searching; onDone: WrxState.search(query.text) }
            }
            Row {
                visible: win.tab === "snaps"
                spacing: 8
                TextBox { id: name; width: 420; placeholder: "Name for a new snapshot, like before-drivers"; onEntered: text => WrxState.snap(text) }
                WrxButton { label: "Take snapshot"; enabled: win.ready && name.text !== ""; onDone: WrxState.snap(name.text) }
            }
        }

        ListView {
            anchors { left: parent.left; right: parent.right; top: top.bottom; bottom: output.top; margins: 16 }
            clip: true; spacing: 6
            model: win.tab === "apps" ? WrxState.results : WrxState.snapshots
            delegate: Rectangle {
                id: row
                required property var modelData
                readonly property bool app: typeof modelData !== "string"
                width: ListView.view.width; height: 52
                color: Theme.surface
                Column {
                    anchors { left: parent.left; right: act.left; verticalCenter: parent.verticalCenter; leftMargin: 12; rightMargin: 12 }
                    Label { width: parent.width; elide: Text.ElideRight; text: row.app ? row.modelData.name + "  " + row.modelData.version + "  · " + row.modelData.repo : row.modelData }
                    Label { width: parent.width; elide: Text.ElideRight; visible: row.app; color: Theme.textDim; text: row.app ? row.modelData.about : "" }
                }
                WrxButton {
                    id: act
                    anchors { right: parent.right; verticalCenter: parent.verticalCenter; rightMargin: 10 }
                    enabled: win.ready
                    hold: !row.app || row.modelData.installed
                    label: !row.app ? "Hold to go back" : row.modelData.installed ? "Hold to remove" : "Install"
                    onDone: {
                        if (!row.app) WrxState.fallback(row.modelData);
                        else if (row.modelData.installed) WrxState.remove(row.modelData.name);
                        else WrxState.install(row.modelData.name);
                    }
                }
            }
        }

        // What the command says.
        Flickable {
            id: output
            anchors { left: parent.left; right: parent.right; bottom: parent.bottom; margins: 16 }
            height: WrxState.log === "" ? 0 : 140
            clip: true
            contentHeight: lines.height
            onContentHeightChanged: contentY = Math.max(0, contentHeight - height)
            Label { id: lines; width: output.width; wrapMode: Text.Wrap; textFormat: Text.PlainText; color: Theme.textDim; text: WrxState.log }
        }

        Shortcut { sequence: "Escape"; onActivated: WrxState.open = false }
    }
}
