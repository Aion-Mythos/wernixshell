// A tall rounded slider: the filled part rises from the bottom to a round handle that carries the icon (and the number
// while you drag). Above `limit` (a fraction of the track) the fill is drawn in the error colour, for volume past 100%.
import QtQuick
import qs.components
import qs.services

Item {
    id: slider
    property string icon
    property real value: 0                 // 0..1 of the track
    property real limit: 1                 // where the red part starts, as a fraction of the track
    property bool dim: false               // greyed out (muted)
    property string valueText
    signal moved(real value)
    signal iconClicked()
    implicitWidth: 26; implicitHeight: 140

    readonly property real clamped: Math.max(0, Math.min(1, value))
    readonly property real handleY: (1 - clamped) * (height - width)
    property bool dragging: false

    Rectangle {
        anchors.fill: parent
        radius: width / 2
        color: Theme.surfaceHigh
        clip: true
        Rectangle {                                       // the filled part
            x: 0; width: parent.width
            y: slider.handleY; height: parent.height - slider.handleY
            radius: width / 2
            color: slider.dim ? Theme.textDim : Theme.accent
            Behavior on y { enabled: !slider.dragging; NumberAnimation { duration: Theme.dur(80) } }
            Rectangle {                                   // the part above the limit
                visible: slider.clamped > slider.limit
                width: parent.width
                height: parent.height * (slider.clamped - slider.limit) / Math.max(slider.clamped, 0.0001)
                radius: width / 2
                color: Theme.error
            }
        }
    }
    Rectangle {                                           // the handle
        width: slider.width; height: slider.width; radius: width / 2
        y: slider.handleY
        color: Theme.text
        Behavior on y { enabled: !slider.dragging; NumberAnimation { duration: Theme.dur(80) } }
        Icon { anchors.centerIn: parent; visible: !slider.dragging; text: slider.icon; size: 15; color: Theme.background }
        Label { anchors.centerIn: parent; visible: slider.dragging; text: Math.round(slider.clamped * 100); color: Theme.background; font.pixelSize: 10; font.weight: Font.Medium }
        TapHandler { onTapped: slider.iconClicked() }
    }
    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.LeftButton
        function update(mouse) { slider.moved(Math.max(0, Math.min(1, 1 - (mouse.y - slider.width / 2) / (height - slider.width)))); }
        onPressed: mouse => { if (mouse.y > slider.handleY + slider.width || mouse.y < slider.handleY) { slider.dragging = true; update(mouse); } else slider.dragging = true; }
        onPositionChanged: mouse => { if (pressed) update(mouse); }
        onReleased: slider.dragging = false
        onCanceled: slider.dragging = false
    }
}
