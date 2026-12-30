// The Wernix Shell login screen (SDDM, Qt 6). Two states, like a lock screen:
//   welcome: the wallpaper and the poster clock; press any key
//   card:    the wallpaper blurs and a big glass card opens: greeting, identity and power on the left, clock, face and
//            password in the middle, a quote and the session on the right.
// Escape goes back to the welcome state. Layout idea inspired by the Caelestia "locklike" login (drawn from scratch).
import QtQuick
import QtQuick.Effects
import "Quotes.js" as Quotes

Rectangle {
    id: root
    width: 1280; height: 800
    color: bg
    focus: true

    // Colours and options from theme.conf (sync-sddm.sh keeps them in step with the shell), with the dark defaults.
    readonly property color bg: config.background || "#0A0F12"
    readonly property color accent: config.accent || "#9EB9CB"
    readonly property color ink: config.text || "#E6EAED"
    readonly property string timeFormat: config.timeFormat || "HH:mm"
    readonly property bool is12: timeFormat.indexOf("AP") >= 0
    readonly property real s: Math.max(0.45, Math.min(width / 1920, height / 1080))      // 1 at 1920 x 1080
    // The lock screen's look, mirrored (sync-sddm.sh copies these from the shell): clock style, colour, size, position and
    // the wallpaper's blur, dim and grain. Without them (an older shell) the original poster look is used.
    readonly property string clockStyle: config.clockStyle || "poster"
    readonly property color clockInk: config.clockInk || ink
    readonly property real clockScale: config.clockScale ? Number(config.clockScale) : 1
    readonly property string clockPosition: config.clockPosition || "centre"
    readonly property bool showDate: config.showDate !== "false"
    readonly property bool customBg: config.bgBlur !== undefined && String(config.bgBlur) !== ""
    readonly property real blurK: customBg ? Number(config.bgBlur) : 1
    readonly property real dimK: config.bgDim !== undefined && String(config.bgDim) !== "" ? Number(config.bgDim) : 0.35
    readonly property real grain: config.bgGrain ? Number(config.bgGrain) : 0
    readonly property real clockX: clockPosition.indexOf("Left") >= 0 ? 0.22 : clockPosition.indexOf("Right") >= 0 ? 0.78 : 0.5
    readonly property real clockY: clockPosition.indexOf("top") === 0 ? 0.26 : clockPosition.indexOf("bottom") === 0 ? 0.68 : 0.40

    property bool open: false
    property real reveal: open ? 1 : 0
    Behavior on reveal { NumberAnimation { duration: 450; easing.type: Easing.OutCubic } }
    property string notice: ""
    property bool busy: false
    property date now: new Date()
    Timer { interval: 1000; running: true; repeat: true; onTriggered: root.now = new Date() }

    FontLoader { id: fPoster; source: "fonts/syncopate-latin-700-normal.woff2" }
    FontLoader { id: fSerif; source: "fonts/instrument-serif-latin-400-italic.woff2" }
    FontLoader { id: fSub; source: "fonts/montserrat-latin-500-normal.woff2" }
    readonly property var quote: Quotes.random()      // [text, author]

    Keys.onPressed: event => {
        if (!open) { open = true; input.forceActiveFocus(); event.accepted = true; }
        else if (event.key === Qt.Key_Escape) { open = false; root.forceActiveFocus(); event.accepted = true; }
    }

    // ---- background ---------------------------------------------------------------------------------------------
    Image {
        id: wall
        anchors.fill: parent
        source: config.wallpaper ? Qt.resolvedUrl(config.wallpaper) : ""
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
        visible: false
    }
    MultiEffect {                 // the blur eases in when the card opens
        anchors.fill: parent; source: wall; visible: wall.status === Image.Ready
        blurEnabled: true; blurMax: Number(config.blur || 64); blur: root.customBg ? Math.min(1, root.blurK * (0.4 + 0.6 * root.reveal)) : root.reveal
    }
    Rectangle { anchors.fill: parent; color: root.bg; opacity: wall.status !== Image.Ready ? 1 : root.customBg ? root.dimK * (0.6 + 0.4 * root.reveal) : 0.25 + 0.3 * root.reveal }
    Image {                       // film grain: also hides banding
        anchors.fill: parent; visible: root.grain > 0.001; source: "grain.png"; fillMode: Image.Tile; opacity: root.grain; smooth: false
    }
    Rectangle {                   // darker toward the edges
        anchors.fill: parent
        gradient: Gradient {
            GradientStop { position: 0.0; color: Qt.rgba(0, 0, 0, 0.35) }
            GradientStop { position: 0.5; color: "transparent" }
            GradientStop { position: 1.0; color: Qt.rgba(0, 0, 0, 0.45) }
        }
    }

    // ---- welcome ------------------------------------------------------------------------------------------------
    Item {
        anchors.fill: parent
        opacity: 1 - root.reveal; visible: opacity > 0.01
        Mark { visible: root.clockStyle !== "poster"; anchors { horizontalCenter: parent.horizontalCenter; top: parent.top; topMargin: 40 * root.s }
               size: 44 * root.s; ring: root.ink; core: root.accent }
        Clock {                    // the lock screen's clock style, at its position
            visible: root.clockStyle !== "poster"
            style: root.clockStyle; date: root.now; ink: root.clockInk; accent: root.accent; is12: root.is12; showDate: root.showDate
            sub: fSub.name; serif: fSerif.name; poster: fPoster.name
            scale: Math.min(root.clockScale * root.s, 0.6 * root.height / Math.max(1, implicitHeight), 0.92 * root.width / Math.max(1, implicitWidth))
            x: root.clockX * root.width - width / 2; y: root.clockY * root.height - height / 2
        }
        Column {
            visible: root.clockStyle === "poster"
            anchors.centerIn: parent
            spacing: 26 * root.s
            Mark { anchors.horizontalCenter: parent.horizontalCenter; size: 96 * root.s; ring: root.ink; core: root.accent }
            Text { anchors.horizontalCenter: parent.horizontalCenter; text: Qt.formatDate(root.now, "dddd").toUpperCase()
                   color: Qt.rgba(root.ink.r, root.ink.g, root.ink.b, 0.92); font.family: fPoster.name; font.bold: true
                   font.pixelSize: 72 * root.s; font.letterSpacing: 28 * root.s }
            Text { anchors.horizontalCenter: parent.horizontalCenter; text: Qt.formatDate(root.now, "d MMMM, yyyy").toUpperCase()
                   color: Qt.rgba(root.ink.r, root.ink.g, root.ink.b, 0.78); font.family: fSub.name; font.pixelSize: 22 * root.s; font.letterSpacing: 7 * root.s }
            Text { anchors.horizontalCenter: parent.horizontalCenter; text: "-  " + Qt.formatTime(root.now, root.timeFormat) + "  -"
                   color: root.accent; font.family: fSub.name; font.pixelSize: 30 * root.s; font.letterSpacing: 5 * root.s }
        }
        Text { anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 48 * root.s }
               text: "Press any key"; color: root.ink; font.family: fSub.name; font.pixelSize: 13 * root.s; font.letterSpacing: 4 * root.s
               font.capitalization: Font.AllUppercase
               SequentialAnimation on opacity { loops: Animation.Infinite
                   NumberAnimation { from: 0.35; to: 0.85; duration: 1400; easing.type: Easing.InOutSine }
                   NumberAnimation { from: 0.85; to: 0.35; duration: 1400; easing.type: Easing.InOutSine } } }
    }

    // ---- the card -----------------------------------------------------------------------------------------------
    Rectangle {
        id: card
        anchors.centerIn: parent
        width: 1350 * root.s; height: 750 * root.s
        radius: 70 * root.s
        color: Qt.rgba(root.bg.r, root.bg.g, root.bg.b, 0.55)
        border.width: 1; border.color: Qt.rgba(root.ink.r, root.ink.g, root.ink.b, 0.10)
        opacity: root.reveal; scale: 0.85 + 0.15 * root.reveal; visible: opacity > 0.01

        readonly property real pad: 30 * root.s
        readonly property real gap: 30 * root.s
        readonly property real colW: (width - 2 * pad - 2 * gap) / 3
        readonly property real colH: height - 2 * pad

        // Left: greeting, identity, power.
        Column {
            x: card.pad; y: card.pad; width: card.colW; spacing: card.gap
            Tile { width: parent.width; height: 190 * root.s; ink: root.ink; tint: root.accent; tintAmount: 0.30; watermark: true; radius: 44 * root.s
                Column { anchors { left: parent.left; leftMargin: 34 * root.s; verticalCenter: parent.verticalCenter } spacing: 8 * root.s
                    Text { text: { const h = root.now.getHours(); return h < 5 ? "Good night" : h < 12 ? "Good morning" : h < 18 ? "Good afternoon" : "Good evening"; }
                           color: root.accent; font.family: fSub.name; font.pixelSize: 15 * root.s; font.letterSpacing: 4 * root.s; font.capitalization: Font.AllUppercase }
                    Text { text: users.currentItem ? users.currentItem.shown : ""; color: root.ink; font.family: fSub.name; font.pixelSize: 38 * root.s } } }
            Tile { width: parent.width; height: card.colH - 380 * root.s - 2 * card.gap; ink: root.ink; tint: root.accent; tintAmount: 0.16; radius: 44 * root.s
                Mark { anchors { horizontalCenter: parent.horizontalCenter; verticalCenter: parent.verticalCenter; verticalCenterOffset: -22 * root.s }
                       size: Math.min(parent.width, parent.height) * 0.5; ring: root.ink; core: root.accent }
                Row { anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 34 * root.s } spacing: 10 * root.s
                    Image { anchors.verticalCenter: parent.verticalCenter; source: Qt.resolvedUrl(config.osLogo || "linux.svg")
                            width: 22 * root.s; height: width; sourceSize: Qt.size(64, 64); fillMode: Image.PreserveAspectFit }
                    Text { anchors.verticalCenter: parent.verticalCenter; color: root.ink; opacity: 0.7
                           text: (config.osName || "Linux").toUpperCase() + (sddm.hostName ? "  ·  " + sddm.hostName : "")
                           font.family: fSub.name; font.pixelSize: 14 * root.s; font.letterSpacing: 5 * root.s } } }
            Row { width: parent.width; height: 190 * root.s; spacing: card.gap
                PowerButton { width: (parent.width - card.gap) / 2; height: parent.height; kind: "power"; ink: root.ink; accent: root.accent
                              allowed: sddm.canPowerOff; onClicked: sddm.powerOff() }
                PowerButton { width: (parent.width - card.gap) / 2; height: parent.height; kind: "reboot"; ink: root.ink; accent: root.accent
                              allowed: sddm.canReboot; onClicked: sddm.reboot() } }
        }

        // Middle: date, clock, face, password.
        Column {
            x: card.pad + card.colW + card.gap; y: card.pad; width: card.colW; height: card.colH
            spacing: 14 * root.s
            Item { width: 1; height: 6 * root.s }
            Text { anchors.horizontalCenter: parent.horizontalCenter; text: Qt.formatDate(root.now, "ddd  •  d MMM").toUpperCase()
                   color: root.ink; font.family: fSub.name; font.bold: true; font.pixelSize: 19 * root.s; font.letterSpacing: 3 * root.s }
            Row { anchors.horizontalCenter: parent.horizontalCenter; spacing: 8 * root.s
                Text { id: hh; text: root.is12 ? Qt.formatTime(root.now, "h AP").split(" ")[0] : Qt.formatTime(root.now, "HH"); color: root.accent; font.family: fSub.name; font.pixelSize: 150 * root.s }
                Text { text: ":"; color: Qt.rgba(root.ink.r, root.ink.g, root.ink.b, 0.45); font.family: fSub.name; font.pixelSize: 110 * root.s; anchors.verticalCenter: hh.verticalCenter; anchors.verticalCenterOffset: -8 * root.s }
                Text { text: Qt.formatTime(root.now, "mm"); color: root.ink; font.family: fSub.name; font.pixelSize: 150 * root.s }
                Text { visible: root.is12; text: Qt.formatTime(root.now, "AP"); color: root.ink; opacity: 0.7; font.family: fSub.name; font.pixelSize: 24 * root.s
                       anchors.bottom: hh.bottom; anchors.bottomMargin: 30 * root.s } }
            Item { width: 1; height: 4 * root.s }
            HexAvatar { anchors.horizontalCenter: parent.horizontalCenter; size: 200 * root.s; accent: root.accent; source: Qt.resolvedUrl("face") }
            Item { width: 1; height: 4 * root.s }

            // One entry per user. Chevrons step through them when there are several.
            ListView {
                id: users
                anchors.horizontalCenter: parent.horizontalCenter
                width: parent.width * 0.8; height: 28 * root.s
                orientation: ListView.Horizontal; interactive: false; clip: true
                model: userModel; currentIndex: userModel.lastIndex
                highlightMoveDuration: 250; snapMode: ListView.SnapOneItem
                delegate: Item {
                    width: users.width; height: users.height
                    property string uname: model.name
                    property string shown: model.realName !== "" ? model.realName : model.name
                    Text { anchors.centerIn: parent; text: parent.shown; color: root.ink; opacity: 0.85
                           font.family: fSub.name; font.pixelSize: 18 * root.s; font.letterSpacing: 2 * root.s }
                }
                Text { visible: users.count > 1; anchors { left: parent.left; verticalCenter: parent.verticalCenter }
                       text: "‹"; color: root.ink; opacity: 0.7; font.pixelSize: 26 * root.s
                       MouseArea { anchors.fill: parent; anchors.margins: -10; onClicked: users.currentIndex = (users.currentIndex + users.count - 1) % users.count } }
                Text { visible: users.count > 1; anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                       text: "›"; color: root.ink; opacity: 0.7; font.pixelSize: 26 * root.s
                       MouseArea { anchors.fill: parent; anchors.margins: -10; onClicked: users.currentIndex = (users.currentIndex + 1) % users.count } }
            }

            // The password pill: it widens on the first key, each typed character is a small hexagon.
            Item {
                anchors.horizontalCenter: parent.horizontalCenter
                width: parent.width; height: 48 * root.s
                Rectangle {
                    id: field
                    anchors.centerIn: parent
                    height: 46 * root.s; radius: height / 2
                    width: (input.text.length > 0 || root.busy ? 360 : 300) * root.s
                    Behavior on width { NumberAnimation { duration: 300; easing.type: Easing.OutBack } }
                    color: Qt.rgba(root.ink.r, root.ink.g, root.ink.b, 0.10)
                    border.width: root.notice !== "" ? 2 : 0; border.color: "#BB4844"
                    SequentialAnimation { id: shake
                        NumberAnimation { target: field; property: "rotation"; to: 6; duration: 70 }
                        NumberAnimation { target: field; property: "rotation"; to: -5; duration: 90 }
                        NumberAnimation { target: field; property: "rotation"; to: 3; duration: 80 }
                        NumberAnimation { target: field; property: "rotation"; to: 0; duration: 70 } }
                    MouseArea { anchors.fill: parent; onClicked: input.forceActiveFocus() }
                    Hex { id: lockHex; anchors { left: parent.left; leftMargin: 16 * root.s; verticalCenter: parent.verticalCenter }
                          size: 18 * root.s; fill: "transparent"; line: root.busy ? root.accent : Qt.rgba(root.ink.r, root.ink.g, root.ink.b, 0.6); lineWidth: 2
                          RotationAnimation on rotation { from: 0; to: 360; duration: 1600; loops: Animation.Infinite; running: root.busy } }
                    Text { visible: input.text === ""; anchors { left: parent.left; leftMargin: 46 * root.s; verticalCenter: parent.verticalCenter }
                           text: root.busy ? "Signing in…" : "Enter your password"; color: root.ink; opacity: 0.5; font.family: fSub.name; font.pixelSize: 14 * root.s }
                    Row {
                        anchors { left: parent.left; leftMargin: 46 * root.s; verticalCenter: parent.verticalCenter }
                        spacing: 5 * root.s
                        Repeater { model: input.text.length
                                   Hex { size: 14 * root.s; fill: root.ink; scale: 0; Component.onCompleted: scale = 1; Behavior on scale { NumberAnimation { duration: 160; easing.type: Easing.OutBack } } } }
                    }
                    TextInput {         // the real input: kept invisible, the hexagons above stand for the characters
                        id: input
                        width: 1; height: 1; opacity: 0
                        echoMode: TextInput.Password
                        enabled: !root.busy
                        onAccepted: root.submit()
                        onTextChanged: root.notice = ""
                        Keys.onEscapePressed: { root.open = false; root.forceActiveFocus(); }
                    }
                    Rectangle {         // the submit button
                        anchors { right: parent.right; rightMargin: 4 * root.s; verticalCenter: parent.verticalCenter }
                        width: 38 * root.s; height: width; radius: width / 2
                        color: root.accent; opacity: input.text.length > 0 ? 1 : 0.35
                        Text { anchors.centerIn: parent; text: "→"; color: root.bg; font.pixelSize: 20 * root.s }
                        MouseArea { anchors.fill: parent; onClicked: root.submit() }
                    }
                }
            }
            Text { anchors.horizontalCenter: parent.horizontalCenter; height: 16 * root.s
                   text: root.notice !== "" ? root.notice : keyboard.capsLock ? "Caps Lock is on" : ""
                   color: root.notice !== "" ? "#FFE2DF" : root.accent; font.family: fSub.name; font.pixelSize: 12 * root.s; font.letterSpacing: 1 }
        }

        // Right: a line of text and the session.
        Column {
            x: card.pad + 2 * (card.colW + card.gap); y: card.pad; width: card.colW; spacing: card.gap
            Tile { width: parent.width; height: (card.colH - card.gap) / 2; ink: root.ink; tint: root.accent; tintAmount: 0.28; radius: 44 * root.s
                Text { x: 30 * root.s; y: -6 * root.s; text: "“"; color: Qt.rgba(root.accent.r, root.accent.g, root.accent.b, 0.55); font.family: fSerif.name; font.pixelSize: 170 * root.s }
                Column { anchors { left: parent.left; right: parent.right; leftMargin: 38 * root.s; rightMargin: 36 * root.s; verticalCenter: parent.verticalCenter; verticalCenterOffset: 26 * root.s } spacing: 20 * root.s
                    Text { width: parent.width; wrapMode: Text.WordWrap; text: root.quote[0]; color: root.ink; font.family: fSerif.name; font.italic: true
                           font.pixelSize: (root.quote[0].length > 80 ? 27 : 33) * root.s; lineHeight: 1.1 }
                    Row { spacing: 12 * root.s
                        Rectangle { width: 34 * root.s; height: 2; color: root.accent; anchors.verticalCenter: parent.verticalCenter }
                        Text { text: root.quote[1].toUpperCase(); color: root.accent; font.family: fSub.name; font.pixelSize: 12 * root.s; font.letterSpacing: 3 * root.s } } } }
            Tile { width: parent.width; height: (card.colH - card.gap) / 2; ink: root.ink; tint: root.accent; tintAmount: 0.14; radius: 44 * root.s
                Text { anchors { right: parent.right; bottom: parent.bottom; rightMargin: 26 * root.s; bottomMargin: 4 * root.s }       // the day of the month, big and faint
                       text: Qt.formatDate(root.now, "d"); color: Qt.rgba(root.accent.r, root.accent.g, root.accent.b, 0.13)
                       font.family: fPoster.name; font.bold: true; font.pixelSize: 190 * root.s }
                ListView {
                    id: sessions
                    width: 0; height: 0; visible: false
                    model: sessionModel; currentIndex: sessionModel.lastIndex
                    delegate: Item { property string sname: model.name }
                }
                MouseArea { anchors.fill: parent; onClicked: if (sessions.count > 1) sessions.currentIndex = (sessions.currentIndex + 1) % sessions.count }
                Column { anchors { left: parent.left; leftMargin: 36 * root.s; right: parent.right; rightMargin: 36 * root.s; verticalCenter: parent.verticalCenter } spacing: 10 * root.s
                    Text { text: "SESSION"; color: root.accent; font.family: fSub.name; font.pixelSize: 13 * root.s; font.letterSpacing: 4 * root.s }
                    Text { width: parent.width; elide: Text.ElideRight; text: sessions.currentItem ? sessions.currentItem.sname : "Default"
                           color: root.ink; font.family: fSub.name; font.pixelSize: 32 * root.s }
                    Text { visible: sessions.count > 1; text: "Click to switch"; color: root.ink; opacity: 0.5; font.family: fSub.name; font.pixelSize: 12 * root.s }
                    Item { width: 1; height: 8 * root.s; visible: keyboard.layouts.length > 1 }
                    Text { visible: keyboard.layouts.length > 1; text: "LAYOUT  " + (keyboard.layouts[keyboard.currentLayout] ? keyboard.layouts[keyboard.currentLayout].shortName : "")
                           color: root.ink; opacity: 0.8; font.family: fSub.name; font.pixelSize: 14 * root.s; font.letterSpacing: 3 * root.s
                           MouseArea { anchors.fill: parent; anchors.margins: -6; onClicked: keyboard.currentLayout = (keyboard.currentLayout + 1) % keyboard.layouts.length } }
                }
            }
        }
    }

    function submit() {
        if (busy || users.currentItem === null) return;
        busy = true; notice = "";
        sddm.login(users.currentItem.uname, input.text, sessions.currentIndex);
    }

    Connections {
        target: sddm
        function onLoginFailed() { root.busy = false; input.text = ""; root.notice = "Wrong password"; shake.restart(); input.forceActiveFocus(); }
        function onLoginSucceeded() { root.open = false; }
    }

    Component.onCompleted: root.forceActiveFocus()
}
