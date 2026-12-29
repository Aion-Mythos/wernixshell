// The password field of the lock screen, in three looks (Settings > Lock Screen > Password field):
//   pill       a field with cut corners, a spinning hexagon at the left and a send button at the right
//   underline  the typed characters over a thin line; Enter sends
//   dots       no box at all, just the characters, centred
// The real TextInput is invisible; what you see stands for the characters. It only emits `submitted(password)`:
// checking it is Lock.qml's job (PAM). A wrong password shakes it (`shake()`). In `preview` mode (the Settings page) it
// takes no input and shows a few made-up characters.
import QtQuick
import qs.components
import qs.config
import qs.services

Item {
    id: pw
    property real s: 1                                  // 1 at 1920 x 1080
    property bool checking: false
    property string notice: ""
    property bool preview: false
    property string style: Settings.lock.passwordStyle
    property bool capsLock: false                       // guessed from the letters typed (Wayland gives no direct flag)
    readonly property int count: preview ? 6 : input.text.length
    property alias text: input.text
    signal submitted(string password)
    signal escaped()
    signal activity()                                   // a key was pressed (the screensaver wakes up)

    implicitWidth: 360 * s; implicitHeight: 72 * s
    function focusInput() { if (!preview) input.forceActiveFocus(); }
    function shake() { shakeAnim.restart(); }

    Item {
        id: holder
        width: parent.width; height: 52 * pw.s
        transform: Translate { id: shiftX }
        SequentialAnimation { id: shakeAnim                                    // a wrong password shakes the field
            NumberAnimation { target: shiftX; property: "x"; to: 16 * pw.s; duration: Theme.dur(70); easing.type: Theme.ease }
            NumberAnimation { target: shiftX; property: "x"; to: -14 * pw.s; duration: Theme.dur(90); easing.type: Theme.ease }
            NumberAnimation { target: shiftX; property: "x"; to: 8 * pw.s; duration: Theme.dur(80); easing.type: Theme.ease }
            NumberAnimation { target: shiftX; property: "x"; to: 0; duration: Theme.dur(70); easing.type: Theme.ease } }

        // pill: the box
        CutShape {
            id: field
            visible: pw.style === "pill"
            anchors.centerIn: parent
            height: 52 * pw.s; topRight: 16 * pw.s; bottomLeft: topRight
            width: (pw.count > 0 || pw.checking ? 360 : 300) * pw.s
            Behavior on width { NumberAnimation { duration: Theme.dur(300); easing.type: Theme.ease } }
            fill: Theme.surfaceHigh; lineWidth: 2; line: pw.notice !== "" ? Theme.error : "transparent"
            Hex { anchors { left: parent.left; leftMargin: 16 * pw.s; verticalCenter: parent.verticalCenter }
                  size: 18 * pw.s; fill: "transparent"; line: pw.checking ? Theme.accent : Qt.alpha(Theme.text, 0.6); lineWidth: 2
                  RotationAnimation on rotation { from: 0; to: 360; duration: 1600; loops: Animation.Infinite; running: pw.checking && field.visible } }
            Hex {         // the send button
                anchors { right: parent.right; rightMargin: 14 * pw.s; verticalCenter: parent.verticalCenter }
                size: 40 * pw.s; fill: Theme.accent; opacity: pw.count > 0 ? 1 : 0.35
                Label { anchors.centerIn: parent; text: "→"; color: Theme.textOnAccent; font.pixelSize: 20 * pw.s }
                MouseArea { anchors.fill: parent; enabled: !pw.preview; onClicked: input.accepted() }
            }
        }
        // underline: the line
        Rectangle {
            visible: pw.style === "underline"
            anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 4 * pw.s }
            width: 340 * pw.s; height: Math.max(2, 2 * pw.s); radius: height / 2
            color: pw.notice !== "" ? Theme.error : pw.count > 0 || pw.checking ? Theme.accent : Qt.alpha(Theme.text, 0.35)
            Behavior on color { ColorAnimation { duration: Theme.dur(200); easing.type: Theme.ease } }
        }

        // the hint, the checking spinner and the typed characters: placed per style
        Label { visible: pw.count === 0
                anchors { horizontalCenter: pw.style === "pill" ? undefined : parent.horizontalCenter; verticalCenter: parent.verticalCenter; verticalCenterOffset: pw.style === "underline" ? -6 * pw.s : 0
                          left: pw.style === "pill" ? parent.left : undefined; leftMargin: field.x + 46 * pw.s }
                text: pw.checking ? "Checking…" : pw.style === "dots" ? "Type to unlock" : "Enter your password"
                color: Theme.textDim; font.family: Theme.fontSub; font.pixelSize: 14 * pw.s }
        Row {
            id: dots
            anchors { verticalCenter: parent.verticalCenter; verticalCenterOffset: pw.style === "underline" ? -8 * pw.s : 0 }
            x: pw.style === "pill" ? field.x + 46 * pw.s : (parent.width - width) / 2
            spacing: 5 * pw.s
            Repeater { model: pw.count
                       Hex { size: (pw.style === "dots" ? 18 : 14) * pw.s; scale: 0; Component.onCompleted: scale = 1
                             Behavior on scale { NumberAnimation { duration: Theme.dur(160); easing.type: Theme.ease } } } }
        }
        Hex { visible: pw.style === "dots" && pw.checking                                // dots style: a turning hexagon while checking
              anchors { horizontalCenter: parent.horizontalCenter; top: parent.bottom; topMargin: 2 * pw.s }
              size: 14 * pw.s; fill: "transparent"; line: Theme.accent; lineWidth: 2
              RotationAnimation on rotation { from: 0; to: 360; duration: 1600; loops: Animation.Infinite; running: pw.checking && pw.style === "dots" } }

        MouseArea { anchors.fill: parent; enabled: !pw.preview; z: -1; onClicked: input.forceActiveFocus() }
        TextInput {         // the real input: kept invisible, the hexagons above stand for the characters
            id: input
            width: 1; height: 1; opacity: 0
            echoMode: TextInput.Password
            enabled: !pw.checking && !pw.preview
            onAccepted: { if (text !== "") { pw.submitted(text); text = ""; } }
            Keys.onEscapePressed: pw.escaped()
            // Caps Lock: a letter that comes out in the opposite case to what Shift says means it is on.
            Keys.onPressed: event => {
                pw.activity();
                if (event.key === Qt.Key_CapsLock) { pw.capsLock = !pw.capsLock; return; }
                const t = event.text;
                if (t.length === 1 && t.toLowerCase() !== t.toUpperCase()) {
                    const shift = (event.modifiers & Qt.ShiftModifier) !== 0;
                    const upper = t === t.toUpperCase();
                    pw.capsLock = upper !== shift;
                }
            }
        }
    }
    Label {
        visible: Settings.lock.capsWarning && pw.capsLock && !pw.preview
        anchors { horizontalCenter: parent.horizontalCenter; top: holder.bottom; topMargin: 6 * pw.s }
        text: "Caps Lock is on"; color: Theme.error; font.family: Theme.fontSub; font.pixelSize: 13 * pw.s; font.letterSpacing: 1
    }
}
