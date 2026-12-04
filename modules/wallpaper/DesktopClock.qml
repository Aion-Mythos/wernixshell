// A clock drawn on the desktop (behind your windows). Where it sits and how it looks are chosen in
// Settings > Wallpaper & style > Desktop.
import QtQuick
import Quickshell
import qs.components
import qs.config
import qs.modules.lock
import qs.services
import "../../utils/LockStyles.js" as LockStyles

Item {
    id: clock
    anchors.fill: parent
    // Wait for shell.json before showing, so the defaults never flash at startup; then fade in.
    visible: Settings.desktop.clock
    opacity: Settings.ready ? 1 : 0
    Behavior on opacity { NumberAnimation { duration: 600 } }
    SystemClock { id: tick; precision: SystemClock.Minutes }
    readonly property bool twelve: Settings.region.clock === "12"
    readonly property string hours: twelve ? Qt.formatTime(tick.date, "h AP").split(" ")[0] : Qt.formatTime(tick.date, "HH")
    readonly property string minutes: Qt.formatTime(tick.date, "mm")
    readonly property string suffix: twelve ? Qt.formatTime(tick.date, "AP") : ""
    readonly property string pos: Settings.desktop.clockPosition
    readonly property string style: Settings.desktop.clockStyle
    readonly property real size: Settings.desktop.clockScale
    readonly property color ink: Theme.c(Settings.desktop.clockColor)     // a theme colour role chosen in Settings
    // The chosen typeface for every line, or each style's own when "auto".
    function fam(own) { return Settings.desktop.clockFont === "auto" ? own : Settings.desktop.clockFont; }

    Item {
        id: box
        width: content.implicitWidth * clock.size; height: content.implicitHeight * clock.size
        readonly property int margin: 72
        // Free placement: drag the clock anywhere. A dragged spot (fractions) wins over the position preset.
        property real dragX: 0
        property real dragY: 0
        readonly property real presetX: clock.pos.endsWith("Left") ? margin + Theme.barLeft : clock.pos.endsWith("Right") ? clock.width - width - margin - Theme.barRight : (clock.width - width) / 2
        readonly property real presetY: clock.pos.startsWith("top") ? margin : clock.pos.startsWith("bottom") ? clock.height - height - margin - Theme.barBottom : (clock.height - height) / 2
        x: (Settings.desktop.clockX >= 0 ? Settings.desktop.clockX * Math.max(0, clock.width - width) : presetX) + dragX
        y: (Settings.desktop.clockY >= 0 ? Settings.desktop.clockY * Math.max(0, clock.height - height) : presetY) + dragY
        DragHandler {
            id: drag
            target: null
            onTranslationChanged: { box.dragX = translation.x; box.dragY = translation.y; }
            onActiveChanged: if (!active) {
                const fx = Math.max(0, Math.min(1, box.x / Math.max(1, clock.width - box.width)));
                const fy = Math.max(0, Math.min(1, box.y / Math.max(1, clock.height - box.height)));
                box.dragX = 0; box.dragY = 0;
                Settings.setMany("desktop", { clockX: fx, clockY: fy });
            }
        }

        Loader {
            id: content
            scale: clock.size; transformOrigin: Item.TopLeft
            sourceComponent: LockStyles.CLOCK_STYLES.some(c => c.value === clock.style && c.value !== "stacked") ? shared : clock.style === "stacked" ? stacked : clock.style === "minimal" ? minimal : clock.style === "big" ? big : clock.style === "greeting" ? greeting : poster
        }
    }

    // The clocks of the lock screen (digital, analog, words, poster looks) are shared with the desktop: same component.
    Component { id: shared
        LockClock { style: clock.style; date: tick.date; ink: clock.ink; accentColor: Theme.accent
                    fontFamily: Settings.desktop.clockFont; is12: clock.twelve; showDate: true } }

    // "Poster": the weekday huge and spread out, the date small and tracked, the time between dashes.
    Component { id: poster
        Column { spacing: 22
            Label { anchors.horizontalCenter: parent.horizontalCenter; text: Qt.formatDate(tick.date, "dddd"); font.capitalization: Font.AllUppercase
                    font.family: clock.fam(Theme.fontPoster); font.weight: Theme.hasAnurati && Settings.desktop.clockFont === "auto" ? Font.Normal : Font.Bold; font.pixelSize: 64; font.letterSpacing: 26; color: Qt.alpha(clock.ink, 0.92) }
            Label { anchors.horizontalCenter: parent.horizontalCenter; text: Qt.formatDate(tick.date, "d MMMM, yyyy."); font.capitalization: Font.AllUppercase
                    font.family: clock.fam(Theme.fontSub); font.weight: Font.Medium; font.pixelSize: 20; font.letterSpacing: 6; color: Qt.alpha(clock.ink, 0.8) }
            Label { anchors.horizontalCenter: parent.horizontalCenter; text: "-  " + clock.hours + ":" + clock.minutes + (clock.suffix !== "" ? " " + clock.suffix : "") + "  -"
                    font.family: clock.fam(Theme.fontSub); font.weight: Font.Medium; font.pixelSize: 24; font.letterSpacing: 4; color: Qt.alpha(clock.ink, 0.8) } }
    }
    // "Greeting": a thin line, a greeting, a three-letter weekday, the date and time, and another thin line.
    Component { id: greeting
        Column { spacing: 16
            Rectangle { anchors.horizontalCenter: parent.horizontalCenter; width: 2; height: 90; color: Qt.alpha(clock.ink, 0.7) }
            Label { anchors.horizontalCenter: parent.horizontalCenter; font.capitalization: Font.AllUppercase; font.family: clock.fam(Theme.fontTech); font.pixelSize: 17; font.letterSpacing: 6; color: Qt.alpha(clock.ink, 0.85)
                    text: { const h = tick.date.getHours(); return h < 5 ? "Good night" : h < 12 ? "Good morning" : h < 18 ? "Good afternoon" : "Good evening"; } }
            Label { anchors.horizontalCenter: parent.horizontalCenter; text: Qt.formatDate(tick.date, "ddd"); font.capitalization: Font.AllUppercase
                    font.family: clock.fam(Theme.fontDots); font.pixelSize: 96; font.letterSpacing: 8; color: Qt.alpha(clock.ink, 0.95) }
            Label { anchors.horizontalCenter: parent.horizontalCenter; text: Qt.formatDate(tick.date, "dd MMMM"); font.capitalization: Font.AllUppercase
                    font.family: clock.fam(Theme.fontTech); font.pixelSize: 16; font.letterSpacing: 5; color: Qt.alpha(clock.ink, 0.85) }
            Label { anchors.horizontalCenter: parent.horizontalCenter; text: clock.hours + ":" + clock.minutes + (clock.suffix !== "" ? " " + clock.suffix : "")
                    font.family: clock.fam(Theme.fontTech); font.pixelSize: 16; font.letterSpacing: 4; color: Qt.alpha(clock.ink, 0.85) }
            Rectangle { anchors.horizontalCenter: parent.horizontalCenter; width: 2; height: 90; color: Qt.alpha(clock.ink, 0.7) } }
    }
    Component { id: big
        Column { spacing: -6
            Row { spacing: 10
                Label { id: t; text: clock.hours + ":" + clock.minutes; font.family: clock.fam(Theme.fontClock); font.weight: Font.Light; font.pixelSize: 150; color: Qt.alpha(clock.ink, 0.92) }
                Label { visible: clock.suffix !== ""; anchors.baseline: t.baseline; text: clock.suffix; font.family: clock.fam(Theme.fontHeading); font.weight: Font.DemiBold; font.pixelSize: 34; color: Theme.accent } }
            Label { text: Qt.formatDate(tick.date, "dddd, d MMMM"); font.family: clock.fam(Theme.fontScript); font.italic: true; font.pixelSize: 30; color: Qt.alpha(clock.ink, 0.75) } }
    }
    Component { id: stacked
        Column { spacing: 0
            Label { anchors.horizontalCenter: parent.horizontalCenter; text: clock.hours; font.family: clock.fam(Theme.fontClock); font.weight: Font.Medium; font.pixelSize: 130; color: Qt.alpha(Theme.accent, 0.95) }
            Label { anchors.horizontalCenter: parent.horizontalCenter; text: clock.minutes; font.family: clock.fam(Theme.fontClock); font.weight: Font.Medium; font.pixelSize: 130; color: Qt.alpha(clock.ink, 0.9) }
            Label { anchors.horizontalCenter: parent.horizontalCenter; text: Qt.formatDate(tick.date, "ddd d MMM"); font.family: clock.fam(Theme.fontScript); font.italic: true; font.pixelSize: 24; color: Qt.alpha(clock.ink, 0.75) } }
    }
    Component { id: minimal
        Column { spacing: 2
            Label { text: clock.hours + ":" + clock.minutes + (clock.suffix !== "" ? " " + clock.suffix : ""); font.family: clock.fam(Theme.fontClock); font.pixelSize: 54; color: Qt.alpha(clock.ink, 0.92) }
            Label { text: Qt.formatDate(tick.date, "dddd, d MMMM"); font.family: clock.fam(Theme.fontScript); font.italic: true; font.pixelSize: 20; color: Qt.alpha(clock.ink, 0.7) } }
    }
}
