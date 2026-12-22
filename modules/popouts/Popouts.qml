// The window that shows bar popouts. One transparent overlay per screen that starts just below the bar (so the bar
// stays clickable). It exists only while a popout is open; a click outside the card closes it.
import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.services
import qs.modules.dashboard

Scope {
    Variants {
        model: Quickshell.screens
        PanelWindow {
            id: win
            required property var modelData
            screen: modelData
            readonly property bool mine: PopoutState.screenName === modelData.name
            visible: mine && (PopoutState.current !== "" || card.opacity > 0)
            anchors { top: true; bottom: true; left: true; right: true }
            margins { top: Theme.barTop; bottom: Theme.barBottom; left: Theme.barLeft; right: Theme.barRight }
            color: "transparent"
            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.namespace: "wernixshell-popouts"

            MouseArea { anchors.fill: parent; enabled: PopoutState.current !== ""; onClicked: PopoutState.close() }

            // Remember what was open so the card keeps its content while it fades out.
            property string shown: ""
            Connections { target: PopoutState; function onCurrentChanged() { if (PopoutState.current !== "") win.shown = PopoutState.current; } }

            Rectangle {
                id: card
                // Beside a vertical bar the card hangs from the side, level with the clicked item.
                x: Theme.barVertical ? (Theme.barPosition === "left" ? 6 : win.width - width - 6)
                                     : Math.max(8, Math.min(win.width - width - 8, PopoutState.anchorX - width / 2))
                y: Theme.barVertical ? Math.max(8, Math.min(win.height - height - 8, PopoutState.anchorY - Theme.barTop - height / 2))
                                     : Theme.barAtBottom ? win.height - height - 6 : 6      // under the bar, or above it when the bar is at the bottom
                width: loader.implicitWidth + 32
                height: loader.implicitHeight + 32
                radius: Theme.radius(18)
                color: Theme.panel
                border { width: Theme.borderWidth; color: Theme.outline }
                opacity: PopoutState.current !== "" ? 1 : 0
                transformOrigin: Theme.barVertical ? (Theme.barPosition === "left" ? Item.Left : Item.Right) : Theme.barAtBottom ? Item.Bottom : Item.Top
                scale: PopoutState.current !== "" ? 1 : 0.96
                Behavior on opacity { NumberAnimation { duration: Theme.dur(140); easing.type: Easing.OutCubic } }
                Behavior on scale { NumberAnimation { duration: Theme.dur(160); easing.type: Easing.OutCubic } }

                MouseArea { anchors.fill: parent }       // clicks on the card itself must not close it
                HoverHandler { onHoveredChanged: PopoutState.cardHover(hovered) }

                Loader {
                    id: loader
                    x: 16; y: 16
                    source: ({ battery: "BatteryPopout.qml", clock: "CalendarPopout.qml", quick: "QuickSettings.qml", media: "MediaPopout.qml" })[win.shown] ?? ""
                }
            }
        }
    }
}
