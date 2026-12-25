// What you see on a locked screen. Two layouts (Settings > Lock Screen > Layout):
//   centred: the wallpaper, a clock of your choice and, after a key press, your face and the password field
//   card:    the original look: the wallpaper blurs and a glass card opens (LockCard.qml)
// Both start in a "welcome" state (press any key); Escape goes back to it. In `preview` mode (the Settings page) it
// takes no input, shows made-up data and never touches PAM or power: it is the same surface, just inert.
import QtQuick
import Quickshell
import qs.components
import qs.config
import qs.modules.dashboard
import qs.services
import "../../utils/LockStyles.js" as LockStyles
import "../../utils/Quotes.js" as Quotes

Item {
    id: surface
    property string notice: ""
    property string hint: ""                   // a quiet line under the password field (the fingerprint prompt)
    property bool checking: false
    property bool preview: false
    property bool secondaryRequested: false    // another monitor when only the main one gets the full screen: the clock and nothing else
    property bool promoted: false              // a key or click on a secondary monitor makes it a full one, so typing there always works
    readonly property bool secondary: secondaryRequested && !promoted
    property bool previewSaver: false          // preview only: show the idle screensaver
    property bool previewOpen: true            // preview only: show the password state or the welcome state
    property bool unlocking: false             // Lock.qml sets it when the password was right: play the unlock animation
    property real enter: preview ? 1 : 0       // 0..1 while the screen locks in (blur and dim come in, the clock scales up)
    property real leave: 0                     // 0..1 while it unlocks
    signal submitted(string password)

    focus: !preview
    readonly property real s: Math.max(0.2, Math.min(width / 1920, height / 1080))      // 1 at 1920 x 1080
    readonly property bool is12: Settings.timeFormat.indexOf("AP") >= 0
    readonly property bool card: Settings.lock.layout === "card"
    property bool open: false
    readonly property bool shown: secondary ? false : preview ? previewOpen : open
    property real reveal: shown ? 1 : 0
    Behavior on reveal { NumberAnimation { duration: Theme.dur(450); easing.type: Easing.OutCubic } }
    readonly property var quote: Quotes.random()      // [text, author]

    // ---- idle screensaver: after a while without a key or mouse move the screen goes dark (any input wakes it) --------
    property bool saver: false
    readonly property bool saverOn: preview ? previewSaver : saver
    function wake() { saver = false; saverTimer.restart(); }
    Timer { id: saverTimer; interval: Math.max(1, Settings.lock.screensaverMinutes) * 60000
            running: Settings.lock.screensaver && !surface.preview && !surface.saver && !surface.unlocking; onTriggered: surface.saver = true }
    // Wake only when the pointer really moved: the handler also reports the same position again whenever something under
    // it animates, which used to restart the timer ~20 times a second so the screensaver never started.
    HoverHandler {
        enabled: !surface.preview
        property point last: Qt.point(-100, -100)
        onPointChanged: {
            const p = point.scenePosition;
            if (Math.abs(p.x - last.x) + Math.abs(p.y - last.y) < 3) return;
            last = p;
            surface.wake();
        }
    }

    Keys.onPressed: event => {
        if (preview) return;
        if (secondary) { promote(); event.accepted = true; return; }
        if (saver) { wake(); event.accepted = true; return; }
        saverTimer.restart();
        if (!open) { open = true; focusPassword(); event.accepted = true; }
        else if (event.key === Qt.Key_Escape) { open = false; surface.forceActiveFocus(); event.accepted = true; }
    }
    function promote() { if (preview || !secondary) return; promoted = true; open = true; wake(); surface.forceActiveFocus(); focusPassword(); }
    function focusPassword() { if (secondary) return; if (card) cardLayout.focusInput(); else password.focusInput(); }
    function goBack() { open = false; surface.forceActiveFocus(); }

    // ---- background ---------------------------------------------------------------------------------------------
    // With "Album art as background" on, the cover of what is playing replaces the picture (blurred by LockBackground).
    Song { id: artSong }
    LockBackground {
        anchors.fill: parent; reveal: surface.reveal; enter: surface.enter; leave: surface.leave
        artUrl: Settings.lock.mediaArtBackground && !surface.preview ? artSong.player?.trackArtUrl ?? "" : ""
    }

    SystemClock { id: clock; precision: Settings.lock.showSeconds || ["analogClassic", "dial"].includes(Settings.lock.clockStyle) ? SystemClock.Seconds : SystemClock.Minutes }

    // ---- everything on top of the wallpaper: it fades, scales and slides for the lock-in and unlock animations --------
    Item {
        id: stage
        anchors.fill: parent
        readonly property string unlockStyle: Settings.lock.unlockAnim
        opacity: (Settings.lock.enterAnim === "none" ? 1 : surface.enter) * (1 - surface.leave)
        scale: (Settings.lock.enterAnim === "blur" ? 0.94 + 0.06 * surface.enter : 1) * (unlockStyle === "zoom" ? 1 + 0.2 * surface.leave : 1)
        y: unlockStyle === "slide" ? -surface.leave * surface.height * 0.18 : 0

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
                // As big as you chose, but never so big that it runs into the password field or off the screen. While the
                // password is open the clock only gets the band between the logo and the face, so a tall clock (stacked,
                // poster) shrinks and stays clear of both instead of drawing over them.
                readonly property real bandTop: 100 * surface.s
                readonly property real bandBottom: Math.max(bandTop + 1, login.y - 16 * surface.s)
                readonly property var at: LockStyles.anchorFor(Settings.lock.clockPosition)
                readonly property real baseScale: Math.min(Settings.lock.clockScale * surface.s, 0.6 * surface.height / Math.max(1, implicitHeight), 0.92 * surface.width / Math.max(1, implicitWidth))
                // Only a clock that sits above the face (not one in a corner) has to make room for it.
                readonly property bool aboveLogin: Math.abs(at[0] * surface.width - surface.width / 2) < (implicitWidth * baseScale + 380 * surface.s) / 2
                readonly property real avoid: aboveLogin ? surface.reveal : 0
                readonly property real maxHeight: (0.6 * surface.height) + (bandBottom - bandTop - 0.6 * surface.height) * avoid
                scale: Math.min(baseScale, maxHeight / Math.max(1, implicitHeight))
                x: at[0] * surface.width - width / 2
                // When the password field opens, a clock in the middle or at the bottom moves up out of its way, and is then
                // kept inside the band above.
                readonly property real wantedY: at[1] * surface.height - (Settings.lock.clockPosition.startsWith("top") ? 0 : 0.12 * surface.height * surface.reveal)
                readonly property real fittedY: Math.max(bandTop + implicitHeight * scale / 2, Math.min(bandBottom - implicitHeight * scale / 2, wantedY))
                y: wantedY + (fittedY - wantedY) * avoid - height / 2
                Behavior on x { NumberAnimation { duration: Theme.dur(300); easing.type: Easing.OutCubic } }
                Behavior on y { NumberAnimation { duration: Theme.dur(300); easing.type: Easing.OutCubic } }
            }

            Column {
                id: login
                anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 210 * surface.s }
                spacing: 18 * surface.s
                opacity: surface.reveal; visible: opacity > 0.01
                transform: Translate { y: (1 - surface.reveal) * 24 * surface.s }
                LockProfile { anchors.horizontalCenter: parent.horizontalCenter; s: surface.s; date: clock.date }
                LockPassword { id: password; anchors.horizontalCenter: parent.horizontalCenter; width: 380 * surface.s; s: surface.s
                               checking: surface.checking; notice: surface.notice; preview: surface.preview
                               onSubmitted: p => surface.submitted(p); onEscaped: surface.goBack(); onActivity: surface.wake() }
                Row { visible: surface.hint !== "" && surface.notice === ""; anchors.horizontalCenter: parent.horizontalCenter; spacing: 8 * surface.s
                      Icon { text: "fingerprint"; size: 18 * surface.s; color: Theme.accent; anchors.verticalCenter: parent.verticalCenter }
                      Label { text: surface.hint; color: Theme.textDim; font.family: Theme.fontSub; font.pixelSize: 12 * surface.s; font.letterSpacing: 1; anchors.verticalCenter: parent.verticalCenter } }
                Label { anchors.horizontalCenter: parent.horizontalCenter; height: 16 * surface.s; text: surface.notice; color: Theme.error
                        font.family: Theme.fontSub; font.pixelSize: 12 * surface.s; font.letterSpacing: 1 }
            }

            LockToggles {
                anchors { top: parent.top; topMargin: 36 * surface.s; right: parent.right; rightMargin: 48 * surface.s }
                scale: surface.s; transformOrigin: Item.TopRight
                preview: surface.preview; visible: Settings.lock.quickToggles && !surface.secondary
            }
            LockWidgets {
                id: widgets
                anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 56 * surface.s }
                scale: Math.min(surface.s, 0.94 * surface.width / Math.max(1, implicitWidth)); transformOrigin: Item.Bottom
                preview: surface.preview; date: clock.date
                visible: !surface.secondary
            }

            Label { anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 210 * surface.s }
                    visible: !surface.shown && !surface.secondary; opacity: 0.6 * (1 - surface.reveal)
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
                onActivity: surface.wake()
            }
        }

    }

    Label { anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 48 * surface.s }
            visible: surface.secondary && !surface.preview; opacity: 0.45 * surface.enter
            text: "Press any key to unlock here"; color: Theme.textDim; font.family: Theme.fontSub; font.pixelSize: 12 * surface.s; font.letterSpacing: 2 }
    MouseArea { anchors.fill: parent; z: 100; enabled: surface.secondary && !surface.preview; onPressed: surface.promote() }

    LockScreensaver { anchors.fill: parent; active: surface.saverOn; s: surface.s; date: clock.date }

    // A wrong password opens the screen (if it was closed), shakes the field and refocuses the input.
    onNoticeChanged: if (notice !== "" && !secondary) {
        open = true;
        if (card) cardLayout.shake(); else password.shake();
        focusPassword();
    }
    Component.onCompleted: { if (!preview) surface.forceActiveFocus(); playEnter(); }

    // ---- lock-in and unlock animations (they honour Settings > Animations: reduced motion = instant) ---------------
    NumberAnimation { id: enterAnim; target: surface; property: "enter"; from: 0; to: 1; duration: Theme.dur(900); easing.type: Easing.OutCubic }
    function playEnter() {
        if (preview && !enterDemo) { enter = 1; return; }
        if (Settings.lock.enterAnim === "none" || Theme.dur(900) === 0) { enter = 1; return; }
        enter = 0; enterAnim.restart();
    }
    property bool enterDemo: false             // the Settings page replays the lock-in on request
    NumberAnimation { id: leaveAnim; target: surface; property: "leave"; from: 0; to: 1; duration: Theme.dur(380); easing.type: Easing.InCubic }
    onUnlockingChanged: {
        if (!unlocking) { leaveAnim.stop(); leave = 0; }        // locked again before the animation ended: bring everything back
        else if (Settings.lock.unlockAnim === "none" || Theme.dur(380) === 0) leave = 1;
        else leaveAnim.restart();
    }
    // The Settings page: show the unlock animation once, then come back.
    SequentialAnimation {
        id: unlockDemo
        NumberAnimation { target: surface; property: "leave"; from: 0; to: 1; duration: Theme.dur(380); easing.type: Easing.InCubic }
        PauseAnimation { duration: 500 }
        PropertyAction { target: surface; property: "leave"; value: 0 }
    }
    function playUnlockDemo() { if (Settings.lock.unlockAnim === "none" || Theme.dur(380) === 0) return; unlockDemo.restart(); }
    function playEnterDemo() { enterDemo = true; playEnter(); }
}
