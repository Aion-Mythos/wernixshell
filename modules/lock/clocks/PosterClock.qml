// Poster clock: the hours over the minutes in one huge, tight block, in three looks: "solid" (filled, heavy), "outline"
// (hollow, drawn with a thin line) and "serif" (a high-contrast serif, italic). The date runs small underneath.
import QtQuick
import QtQuick.Shapes
import qs.components
import qs.services

Column {
    id: clock
    property date date: new Date()
    property color ink: Theme.text
    property color accentColor: Theme.accent
    property string fontFamily: "auto"
    property bool is12: false
    property bool showSeconds: false
    property bool showDate: true
    property string variant: "solid"                       // "solid" | "outline" | "serif"
    readonly property string family: fontFamily !== "auto" ? fontFamily : variant === "serif" ? Theme.fontDramatic : Theme.fontPoster
    readonly property int px: variant === "serif" ? 340 : 300
    readonly property string hh: is12 ? Qt.formatTime(date, "h AP").split(" ")[0] : Qt.formatTime(date, "HH")
    readonly property string mm: Qt.formatTime(date, "mm")

    spacing: variant === "serif" ? -70 : -50

    Repeater {
        model: [clock.hh, clock.mm]
        Item {
            id: line
            required property string modelData
            required property int index
            anchors.horizontalCenter: parent.horizontalCenter
            width: Math.max(metrics.width, 10); height: metrics.height * 0.82
            clip: false
            TextMetrics { id: metrics; text: "00"; font.family: clock.family; font.pixelSize: clock.px; font.weight: clock.variant === "serif" ? Font.Normal : Font.Black; font.italic: clock.variant === "serif" }
            // solid and serif: ordinary text
            Label {
                visible: clock.variant !== "outline"
                anchors.centerIn: parent
                text: line.modelData
                font.family: clock.family; font.pixelSize: clock.px; font.italic: clock.variant === "serif"
                font.weight: clock.variant === "serif" ? Font.Normal : Font.Black
                color: line.index === 0 ? clock.ink : Qt.alpha(clock.ink, 0.88)
            }
            // outline: the glyph shapes stroked and not filled; a faint fill keeps it readable on a busy wallpaper
            Shape {
                visible: clock.variant === "outline"
                anchors.fill: parent
                ShapePath {
                    strokeColor: line.index === 0 ? clock.accentColor : clock.ink; strokeWidth: 3
                    fillColor: Qt.alpha(clock.ink, 0.06); joinStyle: ShapePath.RoundJoin
                    PathText {
                        x: (line.width - metrics.width) / 2; y: -metrics.height * 0.1
                        text: line.modelData
                        font.family: clock.family; font.pixelSize: clock.px; font.weight: Font.Black
                    }
                }
            }
        }
    }
    Label {
        visible: clock.showDate
        anchors.horizontalCenter: parent.horizontalCenter
        topPadding: 40
        text: Qt.formatDate(clock.date, "dddd  •  d MMMM").toUpperCase() + (clock.is12 ? "  •  " + Qt.formatTime(clock.date, "AP") : "")
        font.family: Theme.fontSub; font.weight: Font.Medium; font.pixelSize: 26; font.letterSpacing: 8; color: Qt.alpha(clock.ink, 0.8)
    }
}
