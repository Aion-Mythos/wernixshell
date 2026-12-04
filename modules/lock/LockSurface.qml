// What you see on a locked screen. Two layouts (Settings > Lock Screen > Layout):
//   centred: the wallpaper, a clock of your choice and, after a key press, your face and the password field
//   card:    the original look: the wallpaper blurs and a glass card opens (LockCard.qml)
// Both start in a "welcome" state (press any key); Escape goes back to it. In `preview` mode (the Settings page) it
// takes no input, shows made-up data and never touches PAM or power: it is the same surface, just inert.
import QtQuick
import QtQuick.Effects
import Quickshell
import qs.components
import qs.config
import qs.services
import "../../utils/LockStyles.js" as LockStyles
import "../../utils/Quotes.js" as Quotes

Item {
    id: surface
    property string notice: ""
    property bool checking: false
    property bool preview: false
    property bool previewOpen: true            // preview only: show the password state or the welcome state
    signal submitted(string password)

    focus: !preview
    readonly property real s: Math.max(0.2, Math.min(width / 1920, height / 1080))      // 1 at 1920 x 1080
    readonly property bool is12: Settings.timeFormat.indexOf("AP") >= 0
    readonly property bool card: Settings.lock.layout === "card"
    property bool open: false
    readonly property bool shown: preview ? previewOpen : open
    property real reveal: shown ? 1 : 0
    Behavior on reveal { NumberAnimation { duration: Theme.dur(450); easing.type: Easing.OutCubic } }
    readonly property var quote: Quotes.random()      // [text, author]

    Keys.onPressed: event => {
        if (preview) return;
        if (!open) { open = true; focusPassword(); event.accepted = true; }
        else if (event.key === Qt.Key_Escape) { open = false; surface.forceActiveFocus(); event.accepted = true; }
    }
    function focusPassword() { if (card) cardLayout.focusInput(); else password.focusInput(); }
    function goBack() { open = false; surface.forceActiveFocus(); }

    // ---- background ---------------------------------------------------------------------------------------------
    Image {
        id: wall
        anchors.fill: parent
        source: Wallpapers.current !== "" && !Wallpapers.isVideo(Wallpapers.current) ? "file://" + Wallpapers.current : ""
        fillMode: Image.PreserveAspectCrop
        sourceSize: Qt.size(1920, 1080)
        asynchronous: true
        visible: false
    }
    MultiEffect { anchors.fill: parent; source: wall; visible: wall.status === Image.Ready; blurEnabled: true; blurMax: 64; blur: surface.reveal }
    Rectangle { anchors.fill: parent; color: Theme.background; opacity: wall.status === Image.Ready ? 0.25 + 0.3 * surface.reveal : 1 }
    Rectangle {                                                                       // darker toward the edges
        anchors.fill: parent
        gradient: Gradient {
            GradientStop { position: 0.0; color: Qt.rgba(0, 0, 0, 0.35) }
            GradientStop { position: 0.5; color: "transparent" }
            GradientStop { position: 1.0; color: Qt.rgba(0, 0, 0, 0.45) }
        }
    }

    SystemClock { id: clock; precision: Settings.lock.showSeconds || Settings.lock.clockStyle === "analogClassic" ? SystemClock.Seconds : SystemClock.Minutes }

    // ---- the centred layout ---------------------------------------------------------------------------------------
    Item {
        anchors.fill: parent
        visible: !surface.card

        WernixMark { anchors { horizontalCenter: parent.horizontalCenter; top: parent.top; topMargin: 40 * surface.s }
                     size: 44 * surface.s; spinning: surface.checking }

        LockClock {
            id: lockClock
            style: Settings.lock.clockStyle
            date: clock.date
            ink: Theme.c(Settings.lock.clockColor)
            accentColor: Theme.accent
            fontFamily: Settings.lock.clockFont
            is12: surface.is12
            showSeconds: Settings.lock.showSeconds
            showDate: Settings.lock.showDate
            // As big as you chose, but never so big that it runs into the password field or off the screen.
            scale: Math.min(Settings.lock.clockScale * surface.s, 0.6 * surface.height / Math.max(1, implicitHeight), 0.92 * surface.width / Math.max(1, implicitWidth))
            readonly property var at: LockStyles.anchorFor(Settings.lock.clockPosition)
            x: at[0] * surface.width - width / 2
            y: at[1] * surface.height - height / 2
            Behavior on x { NumberAnimation { duration: Theme.dur(300); easing.type: Easing.OutCubic } }
            Behavior on y { NumberAnimation { duration: Theme.dur(300); easing.type: Easing.OutCubic } }
        }

        Column {
            id: login
            anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 170 * surface.s }
            spacing: 14 * surface.s
            opacity: surface.reveal; visible: opacity > 0.01
            transform: Translate { y: (1 - surface.reveal) * 24 * surface.s }
            Label { anchors.horizontalCenter: parent.horizontalCenter; text: Quickshell.env("USER"); opacity: 0.85
                    font.family: Theme.fontSub; font.pixelSize: 20 * surface.s; font.letterSpacing: 2 * surface.s }
            LockPassword { id: password; anchors.horizontalCenter: parent.horizontalCenter; width: 380 * surface.s; s: surface.s
                           checking: surface.checking; notice: surface.notice; preview: surface.preview
                           onSubmitted: p => surface.submitted(p); onEscaped: surface.goBack() }
            Label { anchors.horizontalCenter: parent.horizontalCenter; height: 16 * surface.s; text: surface.notice; color: Theme.error
                    font.family: Theme.fontSub; font.pixelSize: 12 * surface.s; font.letterSpacing: 1 }
        }

        Label { anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 48 * surface.s }
                visible: !surface.shown; opacity: 0.6 * (1 - surface.reveal)
                text: "Press any key"; font.capitalization: Font.AllUppercase; font.family: Theme.fontSub; font.pixelSize: 13 * surface.s; font.letterSpacing: 4 * surface.s }
    }

    // ---- the card layout ------------------------------------------------------------------------------------------
    Item {
        anchors.fill: parent
        visible: surface.card
        // welcome state of the card layout: the poster clock
        Item {
            anchors.fill: parent
            opacity: 1 - surface.reveal; visible: opacity > 0.01
            Column {
                anchors.centerIn: parent
                spacing: 26 * surface.s
                WernixMark { anchors.horizontalCenter: parent.horizontalCenter; size: 96 * surface.s; spinning: true }
                Label { anchors.horizontalCenter: parent.horizontalCenter; text: Qt.formatDate(clock.date, "dddd"); font.capitalization: Font.AllUppercase
                        font.family: Theme.fontPoster; font.weight: Theme.hasAnurati ? Font.Normal : Font.Bold; font.pixelSize: 72 * surface.s; font.letterSpacing: 28 * surface.s
                        color: Qt.alpha(Theme.text, 0.92) }
                Label { anchors.horizontalCenter: parent.horizontalCenter; text: Qt.formatDate(clock.date, "d MMMM, yyyy"); font.capitalization: Font.AllUppercase
                        font.family: Theme.fontSub; font.weight: Font.Medium; font.pixelSize: 22 * surface.s; font.letterSpacing: 7 * surface.s; color: Qt.alpha(Theme.text, 0.78) }
                Label { anchors.horizontalCenter: parent.horizontalCenter; text: "-  " + Qt.formatTime(clock.date, Settings.timeFormat) + "  -"
                        font.family: Theme.fontSub; font.weight: Font.Medium; font.pixelSize: 30 * surface.s; font.letterSpacing: 5 * surface.s; color: Theme.accent }
            }
            Label { anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 48 * surface.s }
                    text: "Press any key"; font.capitalization: Font.AllUppercase; font.family: Theme.fontSub; font.pixelSize: 13 * surface.s; font.letterSpacing: 4 * surface.s
                    SequentialAnimation on opacity { loops: Animation.Infinite
                        NumberAnimation { from: 0.35; to: 0.85; duration: 1400; easing.type: Easing.InOutSine }
                        NumberAnimation { from: 0.85; to: 0.35; duration: 1400; easing.type: Easing.InOutSine } } }
        }
        LockCard {
            id: cardLayout
            anchors.fill: parent
            s: surface.s; reveal: surface.reveal; checking: surface.checking; notice: surface.notice; preview: surface.preview
            date: clock.date; is12: surface.is12; quote: surface.quote
            onSubmitted: p => surface.submitted(p)
            onEscaped: surface.goBack()
        }
    }

    // A wrong password opens the screen (if it was closed), shakes the field and refocuses the input.
    onNoticeChanged: if (notice !== "") {
        open = true;
        if (card) cardLayout.shake(); else password.shake();
        focusPassword();
    }
    Component.onCompleted: if (!preview) surface.forceActiveFocus()
}
