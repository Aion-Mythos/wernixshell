// The "card" layout of the lock screen (the original look, the same as the login screen in packaging/sddm): the wallpaper
// blurs and a card with cut corners opens with greeting, identity and power on the left, clock, hexagon face and password in the
// middle, a line of text and the date on the right. LockSurface shows it when the layout setting is "card".
import QtQuick
import Quickshell
import qs.components
import qs.config
import qs.services

Item {
    id: root
    property real s: 1                      // 1 at 1920 x 1080
    property real reveal: 0                 // 0 closed .. 1 open
    property bool checking: false
    property string notice: ""
    property bool preview: false
    property date date: new Date()
    property bool is12: false
    property var quote: ["", ""]            // [text, author]
    signal submitted(string password)
    signal escaped()
    signal activity()
    function focusInput() { password.focusInput(); }
    function shake() { password.shake(); }

    // ---- the card -----------------------------------------------------------------------------------------------
    CutShape {
        id: card
        anchors.centerIn: parent
        width: 1350 * root.s; height: 750 * root.s
        topRight: 70 * root.s; bottomLeft: topRight
        fill: Qt.alpha(Theme.background, 0.55)
        opacity: root.reveal; scale: 0.85 + 0.15 * root.reveal; visible: opacity > 0.01

        readonly property real pad: 30 * root.s
        readonly property real gap: 30 * root.s
        readonly property real colW: (width - 2 * pad - 2 * gap) / 3
        readonly property real colH: height - 2 * pad
        readonly property real tileR: 44 * root.s

        // Left: greeting, identity, power.
        Column {
            x: card.pad; y: card.pad; width: card.colW; spacing: card.gap
            LockTile { width: parent.width; height: 190 * root.s; cut: card.tileR
                Column { anchors { left: parent.left; leftMargin: 34 * root.s; verticalCenter: parent.verticalCenter } spacing: 8 * root.s
                    Label { text: { const h = root.date.getHours(); return h < 5 ? "Good night" : h < 12 ? "Good morning" : h < 18 ? "Good afternoon" : "Good evening"; }
                            color: Theme.accent; font.family: Theme.fontSub; font.pixelSize: 15 * root.s; font.letterSpacing: 4 * root.s; font.capitalization: Font.AllUppercase }
                    Label { text: Quickshell.env("USER"); font.family: Theme.fontSub; font.pixelSize: 38 * root.s } } }
            LockTile { width: parent.width; height: card.colH - 380 * root.s - 2 * card.gap; cut: card.tileR
                WernixMark { anchors { horizontalCenter: parent.horizontalCenter; verticalCenter: parent.verticalCenter; verticalCenterOffset: -22 * root.s }
                             size: Math.min(parent.width, parent.height) * 0.5; spinning: root.checking || root.notice === "" }
                Row { anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 34 * root.s } spacing: 10 * root.s
                    Image { anchors.verticalCenter: parent.verticalCenter; source: OsInfo.logo; width: 22 * root.s; height: width; sourceSize: Qt.size(64, 64); fillMode: Image.PreserveAspectFit }
                    Label { anchors.verticalCenter: parent.verticalCenter; text: OsInfo.name; opacity: 0.7; font.family: Theme.fontSub; font.pixelSize: 14 * root.s; font.letterSpacing: 5 * root.s; font.capitalization: Font.AllUppercase } } }
            Row { width: parent.width; height: 190 * root.s; spacing: card.gap
                LockPower { width: (parent.width - card.gap) / 2; height: parent.height; kind: "power"; preview: root.preview }
                LockPower { width: (parent.width - card.gap) / 2; height: parent.height; kind: "reboot"; preview: root.preview } }
        }

        // Middle: date, clock, face, password.
        Column {
            x: card.pad + card.colW + card.gap; y: card.pad; width: card.colW; height: card.colH
            spacing: 14 * root.s
            Item { width: 1; height: 6 * root.s }
            Label { anchors.horizontalCenter: parent.horizontalCenter; text: Qt.formatDate(root.date, "ddd  •  d MMM").toUpperCase()
                    font.family: Theme.fontSub; font.weight: Font.Bold; font.pixelSize: 19 * root.s; font.letterSpacing: 3 * root.s }
            Row { anchors.horizontalCenter: parent.horizontalCenter; spacing: 8 * root.s
                Label { id: hh; text: root.is12 ? Qt.formatTime(root.date, "h AP").split(" ")[0] : Qt.formatTime(root.date, "HH"); color: Theme.accent; font.family: Theme.fontSub; font.pixelSize: 150 * root.s }
                Label { text: ":"; color: Qt.alpha(Theme.text, 0.45); font.family: Theme.fontSub; font.pixelSize: 110 * root.s; anchors.verticalCenter: hh.verticalCenter; anchors.verticalCenterOffset: -8 * root.s }
                Label { text: Qt.formatTime(root.date, "mm"); font.family: Theme.fontSub; font.pixelSize: 150 * root.s }
                Label { visible: root.is12; text: Qt.formatTime(root.date, "AP"); opacity: 0.7; font.family: Theme.fontSub; font.pixelSize: 24 * root.s
                        anchors.bottom: hh.bottom; anchors.bottomMargin: 30 * root.s } }
            Item { width: 1; height: 4 * root.s }
            HexAvatar { anchors.horizontalCenter: parent.horizontalCenter; size: 200 * root.s; source: Paths.url(Paths.home + "/.face") }
            Label { anchors.horizontalCenter: parent.horizontalCenter; text: Quickshell.env("USER"); opacity: 0.85; font.family: Theme.fontSub; font.pixelSize: 18 * root.s; font.letterSpacing: 2 * root.s }

            LockPassword { id: password; anchors.horizontalCenter: parent.horizontalCenter; width: parent.width; s: root.s
                           checking: root.checking; notice: root.notice; preview: root.preview
                           onSubmitted: p => root.submitted(p); onEscaped: root.escaped(); onActivity: root.activity() }
            Label { anchors.horizontalCenter: parent.horizontalCenter; height: 16 * root.s; text: root.notice; color: Theme.error
                    font.family: Theme.fontSub; font.pixelSize: 12 * root.s; font.letterSpacing: 1 }
        }

        // Right: a line of text and the date.
        Column {
            x: card.pad + 2 * (card.colW + card.gap); y: card.pad; width: card.colW; spacing: card.gap
            LockTile { width: parent.width; height: (card.colH - card.gap) / 2; cut: card.tileR
                Label { x: 30 * root.s; y: -6 * root.s; text: "“"; color: Qt.alpha(Theme.accent, 0.55); font.family: Theme.fontSerif; font.pixelSize: 170 * root.s }
                Column { anchors { left: parent.left; right: parent.right; leftMargin: 38 * root.s; rightMargin: 36 * root.s; verticalCenter: parent.verticalCenter; verticalCenterOffset: 26 * root.s } spacing: 20 * root.s
                    Label { width: parent.width; wrapMode: Text.WordWrap; text: root.quote[0]; font.family: Theme.fontSerif; font.italic: true
                            font.pixelSize: (root.quote[0].length > 80 ? 27 : 33) * root.s; lineHeight: 1.1 }
                    Row { spacing: 12 * root.s
                        Rectangle { width: 34 * root.s; height: 2; color: Theme.accent; anchors.verticalCenter: parent.verticalCenter }
                        Label { text: root.quote[1].toUpperCase(); color: Theme.accent; font.family: Theme.fontSub; font.pixelSize: 12 * root.s; font.letterSpacing: 3 * root.s } } } }
            LockTile { width: parent.width; height: (card.colH - card.gap) / 2; cut: card.tileR
                Label { anchors { right: parent.right; bottom: parent.bottom; rightMargin: 26 * root.s; bottomMargin: 4 * root.s }       // the day of the month, big and faint
                        text: Qt.formatDate(root.date, "d"); color: Qt.alpha(Theme.accent, 0.13); font.family: Theme.fontPoster; font.weight: Font.Bold; font.pixelSize: 190 * root.s }
                Column { anchors { left: parent.left; leftMargin: 36 * root.s; right: parent.right; rightMargin: 36 * root.s; verticalCenter: parent.verticalCenter } spacing: 10 * root.s
                    Label { text: "LOCKED"; color: Theme.accent; font.family: Theme.fontSub; font.pixelSize: 13 * root.s; font.letterSpacing: 4 * root.s }
                    Label { width: parent.width; elide: Text.ElideRight; text: Qt.formatDate(root.date, "dddd"); font.family: Theme.fontSub; font.pixelSize: 32 * root.s }
                    Label { text: Qt.formatDate(root.date, "d MMMM yyyy"); opacity: 0.6; font.family: Theme.fontSub; font.pixelSize: 14 * root.s } } }
        }
    }
}
