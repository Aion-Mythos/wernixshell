// Analog clock with three faces: "minimal" (no numbers, small ticks), "classic" (ticks and a seconds hand) and
// "numbered" (the 12 numbers). The hands are plain rectangles turned around the middle, so nothing here needs a
// canvas. 380 px across at scale 1.
import QtQuick
import qs.components
import qs.services

Item {
    id: clock
    property date date: new Date()
    property color ink: Theme.text
    property color accentColor: Theme.accent
    property string fontFamily: "auto"
    property bool is12: false
    property bool showSeconds: false
    property bool showDate: true
    property string face: "minimal"                       // "minimal" | "classic" | "numbered"
    readonly property string family: fontFamily === "auto" ? Theme.fontClock : fontFamily
    readonly property real d: 380                         // diameter
    readonly property real r: d / 2
    readonly property real secs: date.getSeconds()
    readonly property real mins: date.getMinutes() + secs / 60
    readonly property real hrs: (date.getHours() % 12) + mins / 60
    readonly property bool secondHand: face === "classic" || showSeconds

    implicitWidth: d; implicitHeight: d + (showDate ? 70 : 0)

    Item {
        id: dial
        width: clock.d; height: clock.d
        Rectangle {                                       // the face: a faint disc with a rim
            anchors.fill: parent; radius: width / 2
            color: Qt.alpha(Theme.background, clock.face === "minimal" ? 0.18 : 0.38)
            border { width: clock.face === "minimal" ? 1 : 2; color: Qt.alpha(clock.ink, clock.face === "minimal" ? 0.25 : 0.5) }
        }
        Repeater {                                        // ticks: 12 for minimal, 60 for classic, 12 for numbered
            model: clock.face === "classic" ? 60 : 12
            Item {
                required property int index
                readonly property bool major: clock.face !== "classic" || index % 5 === 0
                anchors.fill: parent
                rotation: index * (clock.face === "classic" ? 6 : 30)
                visible: clock.face !== "numbered" || index % 3 !== 0
                Rectangle {
                    x: clock.r - width / 2; y: 12
                    width: major ? 4 : 2; height: major ? 22 : 11; radius: width / 2
                    color: major && (index % 15 === 0 || clock.face !== "classic") ? Qt.alpha(clock.accentColor, 0.95) : Qt.alpha(clock.ink, major ? 0.8 : 0.4)
                }
            }
        }
        Repeater {                                        // the numbers of the "numbered" face
            model: clock.face === "numbered" ? 12 : 0
            Label {
                required property int index
                readonly property real ang: (index + 1) * Math.PI / 6
                x: clock.r + Math.sin(ang) * (clock.r - 44) - width / 2
                y: clock.r - Math.cos(ang) * (clock.r - 44) - height / 2
                text: index + 1
                font.family: clock.family; font.weight: Font.Medium; font.pixelSize: 34
                color: (index + 1) % 3 === 0 ? clock.accentColor : Qt.alpha(clock.ink, 0.9)
            }
        }
        Rectangle {                                       // hour hand
            x: clock.r - width / 2; y: clock.r - height; width: 10; height: clock.r * 0.5; radius: 5
            color: clock.ink; transformOrigin: Item.Bottom; rotation: clock.hrs * 30
        }
        Rectangle {                                       // minute hand
            x: clock.r - width / 2; y: clock.r - height; width: 7; height: clock.r * 0.74; radius: 3.5
            color: Qt.alpha(clock.ink, 0.92); transformOrigin: Item.Bottom; rotation: clock.mins * 6
        }
        Rectangle {                                       // seconds hand, in the accent colour
            visible: clock.secondHand
            x: clock.r - width / 2; y: clock.r - height; width: 3; height: clock.r * 0.86; radius: 1.5
            color: clock.accentColor; transformOrigin: Item.Bottom; rotation: clock.secs * 6
        }
        Rectangle { anchors.centerIn: parent; width: 18; height: 18; radius: 9; color: clock.accentColor }
        Rectangle { anchors.centerIn: parent; width: 6; height: 6; radius: 3; color: Theme.background }
    }
    Label {
        visible: clock.showDate
        anchors { horizontalCenter: parent.horizontalCenter; top: dial.bottom; topMargin: 26 }
        text: Qt.formatDate(clock.date, "dddd, d MMMM"); font.family: Theme.fontSub; font.weight: Font.Medium
        font.pixelSize: 28; font.letterSpacing: 2; color: Qt.alpha(clock.ink, 0.8)
    }
}
