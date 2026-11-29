// The tabs along the top of the dashboard: icon over name, with a line under the active one.
import QtQuick
import qs.components
import qs.services

Item {
    id: bar
    height: 56
    Row {
        anchors.fill: parent
        Repeater {
            model: [{ icon: "dashboard", name: "Dashboard" }, { icon: "music_note", name: "Media" },
                    { icon: "speed", name: "Performance" }, { icon: "partly_cloudy_day", name: "Weather" }]
            Item {
                required property var modelData
                required property int index
                readonly property bool on: DashboardState.tab === index
                width: bar.width / 4; height: bar.height
                Rectangle { anchors { fill: parent; margins: 4 } radius: Theme.radius(14); color: Qt.alpha(Theme.accent, on ? 0.14 : 0)
                            Behavior on color { ColorAnimation { duration: Theme.dur(140) } } }
                Column { anchors.centerIn: parent; spacing: 2
                    Icon { anchors.horizontalCenter: parent.horizontalCenter; text: modelData.icon; size: 22; color: on ? Theme.accent : Theme.textDim }
                    Label { text: modelData.name; font.family: Theme.fontHeading; font.weight: Font.DemiBold; font.pixelSize: 13; color: on ? Theme.accent : Theme.text } }
                Rectangle { anchors { bottom: parent.bottom; horizontalCenter: parent.horizontalCenter } width: on ? parent.width * 0.5 : 0; height: 3; radius: 1.5; color: Theme.accent
                            Behavior on width { NumberAnimation { duration: Theme.dur(160); easing.type: Easing.OutCubic } } }
                TapHandler { onTapped: DashboardState.tab = index }
            }
        }
    }
    Rectangle { anchors { left: parent.left; right: parent.right; bottom: parent.bottom } height: 1; color: Theme.outline }
}
