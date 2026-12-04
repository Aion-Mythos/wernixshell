// The password field of the lock screen. The real TextInput is invisible; what you see stands for the characters.
// It only emits `submitted(password)`: checking it is Lock.qml's job (PAM). In `preview` mode (the Settings page)
// it takes no input and shows a few made-up characters.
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
    readonly property int count: preview ? 6 : input.text.length
    property alias text: input.text
    signal submitted(string password)
    signal escaped()

    implicitWidth: 360 * s; implicitHeight: 48 * s
    function focusInput() { if (!preview) input.forceActiveFocus(); }
    function shake() { shakeAnim.restart(); }

    Rectangle {
        id: field
        anchors.centerIn: parent
        height: 46 * pw.s; radius: height / 2
        width: (pw.count > 0 || pw.checking ? 360 : 300) * pw.s
        Behavior on width { NumberAnimation { duration: Theme.dur(300); easing.type: Easing.OutBack } }
        color: Qt.alpha(Theme.text, 0.10)
        border { width: pw.notice !== "" ? 2 : 0; color: Theme.error }
        SequentialAnimation { id: shakeAnim                                    // a wrong password shakes the pill
            NumberAnimation { target: field; property: "rotation"; to: 6; duration: Theme.dur(70) }
            NumberAnimation { target: field; property: "rotation"; to: -5; duration: Theme.dur(90) }
            NumberAnimation { target: field; property: "rotation"; to: 3; duration: Theme.dur(80) }
            NumberAnimation { target: field; property: "rotation"; to: 0; duration: Theme.dur(70) } }
        MouseArea { anchors.fill: parent; enabled: !pw.preview; onClicked: input.forceActiveFocus() }
        Hex { anchors { left: parent.left; leftMargin: 16 * pw.s; verticalCenter: parent.verticalCenter }
              size: 18 * pw.s; fill: "transparent"; line: pw.checking ? Theme.accent : Qt.alpha(Theme.text, 0.6); lineWidth: 2
              RotationAnimation on rotation { from: 0; to: 360; duration: 1600; loops: Animation.Infinite; running: pw.checking } }
        Label { visible: pw.count === 0; anchors { left: parent.left; leftMargin: 46 * pw.s; verticalCenter: parent.verticalCenter }
                text: pw.checking ? "Checking…" : "Enter your password"; color: Theme.textDim; font.family: Theme.fontSub; font.pixelSize: 14 * pw.s }
        Row {
            anchors { left: parent.left; leftMargin: 46 * pw.s; verticalCenter: parent.verticalCenter }
            spacing: 5 * pw.s
            Repeater { model: pw.count
                       Hex { size: 14 * pw.s; scale: 0; Component.onCompleted: scale = 1; Behavior on scale { NumberAnimation { duration: Theme.dur(160); easing.type: Easing.OutBack } } } }
        }
        TextInput {         // the real input: kept invisible, the hexagons above stand for the characters
            id: input
            width: 1; height: 1; opacity: 0
            echoMode: TextInput.Password
            enabled: !pw.checking && !pw.preview
            onAccepted: { if (text !== "") { pw.submitted(text); text = ""; } }
            Keys.onEscapePressed: pw.escaped()
        }
        Rectangle {         // the submit button
            anchors { right: parent.right; rightMargin: 4 * pw.s; verticalCenter: parent.verticalCenter }
            width: 38 * pw.s; height: width; radius: width / 2
            color: Theme.accent; opacity: pw.count > 0 ? 1 : 0.35
            Label { anchors.centerIn: parent; text: "→"; color: Theme.background; font.pixelSize: 20 * pw.s }
            MouseArea { anchors.fill: parent; enabled: !pw.preview; onClicked: input.accepted() }
        }
    }
}
