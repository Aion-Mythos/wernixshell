// An app icon from the icon theme. If the theme has no such icon, a rounded tile with a glyph (or the app's first
// letter) is shown instead, so there is never an empty gap or a broken-image box.
import QtQuick
import Quickshell
import Quickshell.Widgets
import qs.services

Item {
    id: root
    property string iconName: ""       // an icon-theme name or an absolute file path
    property string glyph: ""          // Material Symbols name, for non-app results (actions, calculator, ...)
    property string label: ""          // the app name; its first letter is the fallback
    property int size: 32

    implicitWidth: size
    implicitHeight: size
    // iconPath(name, true) gives "" when the theme doesn't have the icon.
    readonly property string source: glyph !== "" || iconName === "" ? ""
        : iconName.startsWith("/") ? iconName : Quickshell.iconPath(iconName, true)

    IconImage { anchors.fill: parent; visible: root.source !== ""; source: root.source }

    Rectangle {
        anchors.fill: parent
        visible: root.source === ""
        radius: root.size * 0.25
        color: Theme.surfaceHigh
        Icon { anchors.centerIn: parent; visible: root.glyph !== ""; text: root.glyph; size: root.size * 0.6; color: Theme.accent }
        Label {
            anchors.centerIn: parent
            visible: root.glyph === ""
            text: root.label.charAt(0).toUpperCase()
            font.pixelSize: root.size * 0.5; font.weight: Font.DemiBold
            color: Theme.accent
        }
    }
}
