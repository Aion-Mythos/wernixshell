// The window that shows bar popouts. One transparent overlay per screen that starts just below the bar (so the bar
// stays clickable). It exists only while a popout is open; a click outside the card closes it.
import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.components
import qs.services

Scope {
    Variants {
        model: Quickshell.screens
        PanelWindow {
            id: win
            required property var modelData
            screen: modelData
            readonly property bool mine: PopoutState.screenName === modelData.name
            visible: mine && (PopoutState.current !== "" || card.shown > 0.001)
            anchors { top: true; bottom: true; left: true; right: true }
            margins { top: Theme.barTop; bottom: Theme.barBottom; left: Theme.barLeft; right: Theme.barRight }
            color: "transparent"
            mask: PopoutState.hoverOpened ? onlyCard : null          // one you did not ask for must not catch your clicks
            Region { id: onlyCard; item: card }
            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.namespace: "wernixshell-popouts"

            MouseArea { anchors.fill: parent; enabled: PopoutState.current !== ""; onClicked: PopoutState.close() }

            // Remember what was open so the card keeps its content while it slides back.
            property string shown: ""
            Connections { target: PopoutState; function onCurrentChanged() { if (PopoutState.current !== "") win.shown = PopoutState.current; } }

            Item {
                id: card
                // Beside a vertical bar the card hangs from the side, level with the clicked item.
                property real shown: PopoutState.current !== "" ? 1 : 0
                Behavior on shown { NumberAnimation { duration: Theme.dur(240); easing.type: Theme.ease } }
                x: Theme.barVertical ? (Theme.barPosition === "left" ? -width * (1 - shown) : win.width - width * shown)
                                     : Math.max(8, Math.min(win.width - width - 8, PopoutState.anchorX - width / 2))
                y: Theme.barVertical ? Math.max(8, Math.min(win.height - height - 8, PopoutState.anchorY - Theme.barTop - height / 2))
                                     : Theme.barAtBottom ? win.height - height * shown : -height * (1 - shown)      // under the bar, or above it when the bar is at the bottom
                width: loader.implicitWidth + 48
                height: loader.implicitHeight + 48
                // Joined to the bar, so only the corners away from it are cut.
                readonly property string edge: Theme.barVertical ? Theme.barPosition : Theme.barAtBottom ? "bottom" : "top"
                CutShape {
                    anchors.fill: parent; fill: Theme.panel
                    topLeft: ["right", "bottom"].includes(card.edge) ? 28 : 0; topRight: ["left", "bottom"].includes(card.edge) ? 28 : 0
                    bottomLeft: ["right", "top"].includes(card.edge) ? 28 : 0; bottomRight: ["left", "top"].includes(card.edge) ? 28 : 0
                }

                MouseArea { anchors.fill: parent }       // clicks on the card itself must not close it
                HoverHandler { onHoveredChanged: PopoutState.cardHover(hovered) }

                Loader {
                    id: loader
                    x: 24; y: 24
                    source: ({ battery: "BatteryPopout.qml", media: "MediaPopout.qml", timers: "TimerPopout.qml", drives: "DrivePopout.qml", phone: "PhonePopout.qml" })[win.shown] ?? ""
                }
            }
        }
    }
}
