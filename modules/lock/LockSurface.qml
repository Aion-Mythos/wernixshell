// What you see on a locked screen, in two states (the same look as the login screen in packaging/sddm):
//   welcome: the wallpaper, the poster clock and the Wernix mark; press any key
//   card:    the wallpaper blurs and a glass card opens: greeting, identity and power on the left, clock, hexagon face
//            and password in the middle, a line of text and the date on the right.
// Escape goes back to the welcome state.
import QtQuick
import QtQuick.Effects
import Quickshell
import qs.components
import qs.config
import qs.services
import "../../utils/Quotes.js" as Quotes

Item {
    id: surface
    property string notice: ""
    property bool checking: false
    signal submitted(string password)

    focus: true
    readonly property real s: Math.max(0.45, Math.min(width / 1920, height / 1080))      // 1 at 1920 x 1080
    readonly property bool is12: Settings.timeFormat.indexOf("AP") >= 0
    property bool open: false
    property real reveal: open ? 1 : 0
    Behavior on reveal { NumberAnimation { duration: 450; easing.type: Easing.OutCubic } }
    readonly property var quote: Quotes.random()      // [text, author]

    Keys.onPressed: event => {
        if (!open) { open = true; input.forceActiveFocus(); event.accepted = true; }
        else if (event.key === Qt.Key_Escape) { open = false; surface.forceActiveFocus(); event.accepted = true; }
    }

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

    SystemClock { id: clock; precision: SystemClock.Seconds }

    // ---- welcome ------------------------------------------------------------------------------------------------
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

    // ---- the card -----------------------------------------------------------------------------------------------
    Rectangle {
        id: card
        anchors.centerIn: parent
        width: 1350 * surface.s; height: 750 * surface.s
        radius: 70 * surface.s
        color: Qt.alpha(Theme.background, 0.55)
        border { width: 1; color: Qt.alpha(Theme.text, 0.10) }
        opacity: surface.reveal; scale: 0.85 + 0.15 * surface.reveal; visible: opacity > 0.01

        readonly property real pad: 30 * surface.s
        readonly property real gap: 30 * surface.s
        readonly property real colW: (width - 2 * pad - 2 * gap) / 3
        readonly property real colH: height - 2 * pad
        readonly property real tileR: 44 * surface.s

        // Left: greeting, identity, power.
        Column {
            x: card.pad; y: card.pad; width: card.colW; spacing: card.gap
            LockTile { width: parent.width; height: 190 * surface.s; radius: card.tileR; tintAmount: 0.30; watermark: true
                Column { anchors { left: parent.left; leftMargin: 34 * surface.s; verticalCenter: parent.verticalCenter } spacing: 8 * surface.s
                    Label { text: { const h = clock.date.getHours(); return h < 5 ? "Good night" : h < 12 ? "Good morning" : h < 18 ? "Good afternoon" : "Good evening"; }
                            color: Theme.accent; font.family: Theme.fontSub; font.pixelSize: 15 * surface.s; font.letterSpacing: 4 * surface.s; font.capitalization: Font.AllUppercase }
                    Label { text: Quickshell.env("USER"); font.family: Theme.fontSub; font.pixelSize: 38 * surface.s } } }
            LockTile { width: parent.width; height: card.colH - 380 * surface.s - 2 * card.gap; radius: card.tileR; tintAmount: 0.16
                WernixMark { anchors { horizontalCenter: parent.horizontalCenter; verticalCenter: parent.verticalCenter; verticalCenterOffset: -22 * surface.s }
                             size: Math.min(parent.width, parent.height) * 0.5; spinning: surface.checking || surface.notice === "" }
                Label { anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 34 * surface.s }
                        text: "WERNIX OS"; opacity: 0.7; font.family: Theme.fontSub; font.pixelSize: 14 * surface.s; font.letterSpacing: 5 * surface.s } }
            Row { width: parent.width; height: 190 * surface.s; spacing: card.gap
                LockPower { width: (parent.width - card.gap) / 2; height: parent.height; kind: "power" }
                LockPower { width: (parent.width - card.gap) / 2; height: parent.height; kind: "reboot" } }
        }

        // Middle: date, clock, face, password.
        Column {
            x: card.pad + card.colW + card.gap; y: card.pad; width: card.colW; height: card.colH
            spacing: 14 * surface.s
            Item { width: 1; height: 6 * surface.s }
            Label { anchors.horizontalCenter: parent.horizontalCenter; text: Qt.formatDate(clock.date, "ddd  •  d MMM").toUpperCase()
                    font.family: Theme.fontSub; font.weight: Font.Bold; font.pixelSize: 19 * surface.s; font.letterSpacing: 3 * surface.s }
            Row { anchors.horizontalCenter: parent.horizontalCenter; spacing: 8 * surface.s
                Label { id: hh; text: surface.is12 ? Qt.formatTime(clock.date, "h AP").split(" ")[0] : Qt.formatTime(clock.date, "HH")   /* "h" alone is 24-hour: it needs AP in the format to be 12-hour */; color: Theme.accent; font.family: Theme.fontSub; font.pixelSize: 150 * surface.s }
                Label { text: ":"; color: Qt.alpha(Theme.text, 0.45); font.family: Theme.fontSub; font.pixelSize: 110 * surface.s; anchors.verticalCenter: hh.verticalCenter; anchors.verticalCenterOffset: -8 * surface.s }
                Label { text: Qt.formatTime(clock.date, "mm"); font.family: Theme.fontSub; font.pixelSize: 150 * surface.s }
                Label { visible: surface.is12; text: Qt.formatTime(clock.date, "AP"); opacity: 0.7; font.family: Theme.fontSub; font.pixelSize: 24 * surface.s
                        anchors.bottom: hh.bottom; anchors.bottomMargin: 30 * surface.s } }
            Item { width: 1; height: 4 * surface.s }
            HexAvatar { anchors.horizontalCenter: parent.horizontalCenter; size: 200 * surface.s; source: "file://" + Paths.home + "/.face" }
            Label { anchors.horizontalCenter: parent.horizontalCenter; text: Quickshell.env("USER"); opacity: 0.85; font.family: Theme.fontSub; font.pixelSize: 18 * surface.s; font.letterSpacing: 2 * surface.s }

            // The password pill: it widens on the first key, each typed character is a small hexagon.
            Item {
                anchors.horizontalCenter: parent.horizontalCenter
                width: parent.width; height: 48 * surface.s
                Rectangle {
                    id: field
                    anchors.centerIn: parent
                    height: 46 * surface.s; radius: height / 2
                    width: (input.text.length > 0 || surface.checking ? 360 : 300) * surface.s
                    Behavior on width { NumberAnimation { duration: 300; easing.type: Easing.OutBack } }
                    color: Qt.alpha(Theme.text, 0.10)
                    border { width: surface.notice !== "" ? 2 : 0; color: Theme.error }
                    SequentialAnimation { id: shake                                    // a wrong password shakes the pill
                        NumberAnimation { target: field; property: "rotation"; to: 6; duration: 70 }
                        NumberAnimation { target: field; property: "rotation"; to: -5; duration: 90 }
                        NumberAnimation { target: field; property: "rotation"; to: 3; duration: 80 }
                        NumberAnimation { target: field; property: "rotation"; to: 0; duration: 70 } }
                    MouseArea { anchors.fill: parent; onClicked: input.forceActiveFocus() }
                    Hex { anchors { left: parent.left; leftMargin: 16 * surface.s; verticalCenter: parent.verticalCenter }
                          size: 18 * surface.s; fill: "transparent"; line: surface.checking ? Theme.accent : Qt.alpha(Theme.text, 0.6); lineWidth: 2
                          RotationAnimation on rotation { from: 0; to: 360; duration: 1600; loops: Animation.Infinite; running: surface.checking } }
                    Label { visible: input.text === ""; anchors { left: parent.left; leftMargin: 46 * surface.s; verticalCenter: parent.verticalCenter }
                            text: surface.checking ? "Checking…" : "Enter your password"; color: Theme.textDim; font.family: Theme.fontSub; font.pixelSize: 14 * surface.s }
                    Row {
                        anchors { left: parent.left; leftMargin: 46 * surface.s; verticalCenter: parent.verticalCenter }
                        spacing: 5 * surface.s
                        Repeater { model: input.text.length
                                   Hex { size: 14 * surface.s; scale: 0; Component.onCompleted: scale = 1; Behavior on scale { NumberAnimation { duration: 160; easing.type: Easing.OutBack } } } }
                    }
                    TextInput {         // the real input: kept invisible, the hexagons above stand for the characters
                        id: input
                        width: 1; height: 1; opacity: 0
                        echoMode: TextInput.Password
                        enabled: !surface.checking
                        onAccepted: { if (text !== "") { surface.submitted(text); text = ""; } }
                        Keys.onEscapePressed: { surface.open = false; surface.forceActiveFocus(); }
                    }
                    Rectangle {         // the submit button
                        anchors { right: parent.right; rightMargin: 4 * surface.s; verticalCenter: parent.verticalCenter }
                        width: 38 * surface.s; height: width; radius: width / 2
                        color: Theme.accent; opacity: input.text.length > 0 ? 1 : 0.35
                        Label { anchors.centerIn: parent; text: "→"; color: Theme.background; font.pixelSize: 20 * surface.s }
                        MouseArea { anchors.fill: parent; onClicked: input.accepted() }
                    }
                }
            }
            Label { anchors.horizontalCenter: parent.horizontalCenter; height: 16 * surface.s; text: surface.notice; color: Theme.error
                    font.family: Theme.fontSub; font.pixelSize: 12 * surface.s; font.letterSpacing: 1 }
        }

        // Right: a line of text and the date.
        Column {
            x: card.pad + 2 * (card.colW + card.gap); y: card.pad; width: card.colW; spacing: card.gap
            LockTile { width: parent.width; height: (card.colH - card.gap) / 2; radius: card.tileR; tintAmount: 0.28
                Label { x: 30 * surface.s; y: -6 * surface.s; text: "“"; color: Qt.alpha(Theme.accent, 0.55); font.family: Theme.fontSerif; font.pixelSize: 170 * surface.s }
                Column { anchors { left: parent.left; right: parent.right; leftMargin: 38 * surface.s; rightMargin: 36 * surface.s; verticalCenter: parent.verticalCenter; verticalCenterOffset: 26 * surface.s } spacing: 20 * surface.s
                    Label { width: parent.width; wrapMode: Text.WordWrap; text: surface.quote[0]; font.family: Theme.fontSerif; font.italic: true
                            font.pixelSize: (surface.quote[0].length > 80 ? 27 : 33) * surface.s; lineHeight: 1.1 }
                    Row { spacing: 12 * surface.s
                        Rectangle { width: 34 * surface.s; height: 2; color: Theme.accent; anchors.verticalCenter: parent.verticalCenter }
                        Label { text: surface.quote[1].toUpperCase(); color: Theme.accent; font.family: Theme.fontSub; font.pixelSize: 12 * surface.s; font.letterSpacing: 3 * surface.s } } } }
            LockTile { width: parent.width; height: (card.colH - card.gap) / 2; radius: card.tileR; tintAmount: 0.14
                Label { anchors { right: parent.right; bottom: parent.bottom; rightMargin: 26 * surface.s; bottomMargin: 4 * surface.s }       // the day of the month, big and faint
                        text: Qt.formatDate(clock.date, "d"); color: Qt.alpha(Theme.accent, 0.13); font.family: Theme.fontPoster; font.weight: Font.Bold; font.pixelSize: 190 * surface.s }
                Column { anchors { left: parent.left; leftMargin: 36 * surface.s; right: parent.right; rightMargin: 36 * surface.s; verticalCenter: parent.verticalCenter } spacing: 10 * surface.s
                    Label { text: "LOCKED"; color: Theme.accent; font.family: Theme.fontSub; font.pixelSize: 13 * surface.s; font.letterSpacing: 4 * surface.s }
                    Label { width: parent.width; elide: Text.ElideRight; text: Qt.formatDate(clock.date, "dddd"); font.family: Theme.fontSub; font.pixelSize: 32 * surface.s }
                    Label { text: Qt.formatDate(clock.date, "d MMMM yyyy"); opacity: 0.6; font.family: Theme.fontSub; font.pixelSize: 14 * surface.s } } }
        }
    }

    // A wrong password opens the card (if it was closed), shakes the pill and refocuses the input.
    onNoticeChanged: if (notice !== "") { open = true; shake.restart(); input.forceActiveFocus(); }
    Component.onCompleted: surface.forceActiveFocus()
}
