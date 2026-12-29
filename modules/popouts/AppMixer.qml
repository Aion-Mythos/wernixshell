// A volume for each app that is playing, folded away under one line of the control panel. The line is only there while
// something plays.
pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import Quickshell.Services.Pipewire
import qs.components
import qs.services

Column {
    id: mixer
    property bool unfolded: false
    property int line: 46
    property alias head: headRow             // where the keyboard goes back to after Escape
    signal toggled()

    // A stream's properties, volume and mute are only known while it is tracked.
    readonly property var streams: Pipewire.nodes.values.filter(n => n.audio && n.isStream)
    PwObjectTracker { objects: mixer.streams }
    // Not the short pings of the shell and of notifications.
    readonly property var apps: streams.filter(n => n.properties["media.class"] === "Stream/Output/Audio" && n.properties["media.role"] !== "Notification")
    onAppsChanged: if (unfolded && apps.length === 0) toggled()
    function label(n) { return n.properties["application.name"] || n.description || n.name; }

    visible: apps.length > 0
    spacing: 2

    PanelRow {
        id: headRow
        implicitHeight: mixer.line; more: true; unfolded: mixer.unfolded
        icon: "speaker"; text: "App volume"
        words: mixer.apps.map(n => mixer.label(n)).join(", ")
        onClicked: mixer.toggled()
        onOpened: mixer.toggled()
    }
    Repeater {
        // ScriptModel keeps the sliders while other apps start and stop; a bare array would drop a drag and the focus.
        model: ScriptModel { values: mixer.unfolded ? mixer.apps : [] }
        Row {
            id: app
            required property var modelData
            readonly property string name: mixer.label(modelData)
            readonly property bool muted: modelData.audio?.muted ?? false
            x: 16; width: mixer.width - 16; spacing: 12
            AppIcon {
                size: 32; anchors.verticalCenter: parent.verticalCenter
                label: app.name
                iconName: app.modelData.properties["application.icon-name"]
                    || DesktopEntries.heuristicLookup(app.modelData.properties["application.process.binary"] || app.name)?.icon
                    || app.name.toLowerCase()
            }
            Column {
                width: parent.width - 44; spacing: 4
                Label { width: parent.width; elide: Text.ElideRight; textFormat: Text.PlainText; text: app.name; font.pixelSize: 12; color: Theme.textDim }
                PanelSlider {
                    width: parent.width
                    text: app.name + (app.muted ? " volume, muted" : " volume")
                    icon: app.muted ? "volume_off" : "volume_up"; iconButton: true
                    off: app.muted; value: app.modelData.audio?.volume ?? 0
                    onMoved: v => app.modelData.audio.volume = v
                    onIconClicked: app.modelData.audio.muted = !app.muted
                }
            }
        }
    }
}
