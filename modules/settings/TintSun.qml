// A small secret in the Theme Center header: a faint sun that flips the dark look of the Wernix palettes between Deep
// (near-black, the default) and Tinted (lifted, clearly coloured). It is low contrast on purpose, has no label, warms up
// a little on hover and only explains itself after a 1.5 s hover. The choice is saved as theme.themeVariant and is
// remembered for dark mode even while light mode is on. It is not in the Settings search; docs/themes.md lists it.
import QtQuick
import qs.components
import qs.config
import qs.services

Item {
    id: sun
    width: 30; height: 30

    readonly property bool tinted: Settings.theme.themeVariant === "tinted"
    readonly property bool hasTint: Themes.hasVariants(Settings.theme.name)      // community, custom and Dynamic themes have none
    property bool tipShown: false

    function toggle() {
        if (Settings.appearance.animations) spin.restart();       // reduced motion: no spin
        if (!hasTint) {
            Toasts.show("wb_twilight", "This theme has no tint", "Only the Wernix palettes have a warmer side.");
            return;
        }
        const next = tinted ? "deep" : "tinted";
        Settings.set("theme", "themeVariant", next);
        // In light mode nothing changes yet: say where it will show.
        Toasts.show("sunny", next === "tinted" ? "Tinted mode unlocked" : "Back to deep", Settings.theme.mode === "light" ? "You will see it in dark mode." : "");
    }

    Rectangle {      // hover wash
        anchors.fill: parent; radius: width / 2
        color: Qt.alpha(Theme.text, hover.hovered ? 0.08 : 0)
        Behavior on color { ColorAnimation { duration: Theme.dur(140) } }
    }
    Icon {
        id: glyph
        anchors.centerIn: parent
        text: "sunny"; size: 16
        // faint at rest (a touch warmer once Tinted is on), clearer under the mouse
        color: hover.hovered ? Qt.alpha(Theme.text, 0.6) : sun.tinted ? Qt.alpha(Theme.c("warning"), 0.5) : Qt.alpha(Theme.text, 0.2)
        Behavior on color { ColorAnimation { duration: Theme.dur(160) } }
        NumberAnimation on rotation { id: spin; running: false; from: 0; to: 360; duration: Theme.dur(700); easing.type: Easing.OutCubic }
    }
    HoverHandler { id: hover; cursorShape: Qt.PointingHandCursor }
    TapHandler { onTapped: sun.toggle() }

    // The tooltip: only after the mouse has rested for 1.5 s.
    Timer { id: tipTimer; interval: 1500; running: hover.hovered; onTriggered: sun.tipShown = true }
    Connections { target: hover; function onHoveredChanged() { if (!hover.hovered) sun.tipShown = false; } }
    Rectangle {
        visible: opacity > 0
        opacity: sun.tipShown && hover.hovered ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: Theme.dur(140) } }
        anchors { right: parent.left; rightMargin: 6; verticalCenter: parent.verticalCenter }
        width: tip.implicitWidth + 20; height: tip.implicitHeight + 12
        radius: Theme.radius(10)
        color: Theme.surfaceHigh
        border { width: Theme.borderWidth; color: Theme.outline }
        Label { id: tip; anchors.centerIn: parent; text: "Something warmer…"; color: Theme.textDim; font.pixelSize: 12 }
    }
}
