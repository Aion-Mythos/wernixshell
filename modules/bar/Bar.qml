// The bar: one PanelWindow per screen, pinned to an edge (top, bottom, left or right). Its thickness is a setting
// (Theme.barHeight), and it reserves that space. What is in it, and how each style looks, is in BarContent.qml.
import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.config
import qs.services

PanelWindow {
    id: bar
    readonly property bool vertical: Theme.barVertical
    anchors {
        top: vertical || !Theme.barAtBottom; bottom: vertical || Theme.barAtBottom
        left: !vertical || Theme.barPosition === "left"; right: !vertical || Theme.barPosition === "right"
    }
    implicitHeight: vertical ? 0 : Theme.barHeight
    implicitWidth: vertical ? Theme.barHeight : 0
    WlrLayershell.namespace: "wernixshell-bar"
    color: "transparent"                             // the content draws the bar; the gaps show the desktop
    // Shapes made before the window is on the screen are sometimes never painted, so the content waits for it.
    Loader { anchors.fill: parent; active: bar.backingWindowVisible; sourceComponent: BarContent {} }
    LazyLoader { active: Settings.bar.style === "frame"; Frame { screen: bar.screen } }
}
