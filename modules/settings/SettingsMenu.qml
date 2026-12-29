// The drop-down menu layer. A row (SelectRow) asks SettingsState to open a menu; this draws it above everything,
// under the row that asked (or above it when there is no room below), and closes it on a click anywhere else.
import QtQuick
import qs.components
import qs.services

Item {
    id: layer
    readonly property var menu: SettingsState.menu
    visible: menu !== null
    property int hot: -1                 // the option the keyboard is on
    onMenuChanged: hot = menu ? menu.options.findIndex(o => o.value === menu.current) : -1
    function pickHot() {
        const m = SettingsState.menu;
        if (!m || hot < 0 || hot >= m.options.length) return;
        SettingsState.closeMenu();
        m.pick(m.options[hot].value);
    }
    Shortcut { enabled: layer.menu !== null; sequence: "Down"; onActivated: { layer.hot = Math.min(layer.menu.options.length - 1, layer.hot + 1); layer.reveal(); } }
    Shortcut { enabled: layer.menu !== null; sequence: "Up"; onActivated: { layer.hot = Math.max(0, layer.hot - 1); layer.reveal(); } }
    Shortcut { enabled: layer.menu !== null; sequence: "Return"; onActivated: layer.pickHot() }
    function reveal() { scroller.contentY = Math.max(0, Math.min(scroller.contentHeight - scroller.height, Math.max(hot * 36 + 36 - scroller.height, Math.min(scroller.contentY, hot * 36)))); }

    // Click outside = close. Clicks that land inside the menu box are left to the options: a TapHandler does not
    // stop this area from also seeing the click, which used to close the menu before the option could be chosen.
    MouseArea {
        anchors.fill: parent
        onClicked: mouse => {
            const p = mapToItem(box, mouse.x, mouse.y);
            if (p.x < 0 || p.y < 0 || p.x > box.width || p.y > box.height) SettingsState.closeMenu();
        }
    }

    Rectangle {
        id: box
        visible: layer.menu !== null
        // The box is laid out at normal size and scaled up with the window; x and y are where its top-left corner lands.
        readonly property real k: SettingsState.uiScale
        scale: k
        transformOrigin: Item.TopLeft
        width: Math.max((layer.menu?.w ?? 0) / k, 190)
        // As tall as the options, but never taller than the window: a long list (fonts) scrolls inside the box.
        readonly property real maxHeight: Math.min((layer.height - 24) / k, 6.5 * 36 + 12)    // about six options, then it scrolls
        height: Math.min(list.implicitHeight + 12, maxHeight)
        color: "transparent"
        CutShape { anchors.fill: parent; bottomRight: 18; fill: SettingsState.popoverFill; line: Theme.c("outline") }
        x: Math.min(Math.max(8, (layer.menu?.x ?? 0) + (layer.menu?.w ?? 0) - width * k), layer.width - width * k - 8)   // right edges line up
        // Below the row if it fits, else above it, and always inside the window.
        y: {
            const vh = height * k, below = layer.menu?.y ?? 0, above = below - (layer.menu?.h ?? 0) - 8 - vh;
            const want = below + vh > layer.height - 8 ? above : below;
            return Math.max(12, Math.min(want, layer.height - vh - 12));
        }
        opacity: layer.menu !== null ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: Theme.dur(120); easing.type: Theme.ease } }

        Flickable {
            id: scroller
            anchors { fill: parent; margins: 6 }
            contentHeight: list.implicitHeight
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            // Each time a menu opens, scroll so the chosen option is in view.
            Connections {
                target: layer
                function onMenuChanged() {
                    if (!layer.menu) return;
                    const i = layer.menu.options.findIndex(o => o.value === layer.menu.current);
                    scroller.contentY = i < 0 ? 0 : Math.max(0, Math.min(scroller.contentHeight - scroller.height, i * 36 - scroller.height / 2));
                }
            }
        Column {
            id: list
            width: scroller.width
            Repeater {
                model: layer.menu?.options ?? []
                Rectangle {
                    id: option
                    required property var modelData
                    required property int index
                    readonly property bool on: SettingsState.menu !== null && modelData.value === SettingsState.menu.current
                    width: list.width; height: 36
                    // The keyboard's and the pointer's option is washed, the chosen one solid.
                    color: on ? Theme.accent : hover.hovered || layer.hot === index ? Qt.alpha(Theme.text, 0.10) : "transparent"
                    Behavior on color { ColorAnimation { duration: Theme.dur(100); easing.type: Theme.ease } }
                    Label { x: 12; anchors.verticalCenter: parent.verticalCenter; text: option.modelData.label
                            width: parent.width - 48; elide: Text.ElideRight; color: option.on ? Theme.textOnAccent : Theme.text; font.weight: option.on ? Font.Bold : Font.Normal }
                    Rectangle { visible: option.on && layer.hot === option.index; anchors { left: parent.left; right: parent.right; bottom: parent.bottom; margins: 4 } height: 2; color: Theme.textOnAccent }
                    Icon { visible: option.on; anchors { right: parent.right; rightMargin: 10; verticalCenter: parent.verticalCenter }
                           text: "check"; size: 18; color: Theme.textOnAccent }
                    HoverHandler { id: hover; onHoveredChanged: if (hovered) layer.hot = option.index }
                    TapHandler {
                        onTapped: {
                            // Read the state directly: the layer's own `menu` copy can already be cleared at this point.
                            const menu = SettingsState.menu;
                            if (!menu) return;                // a second click while the menu is already closing
                            SettingsState.closeMenu();
                            menu.pick(option.modelData.value);
                        }
                    }
                }
            }
        }
        }
    }
}