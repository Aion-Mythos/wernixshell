// The clock of the lock screen: picks one of the clocks in clocks/ by style (see utils/LockStyles.js). They all take
// the same properties, so a style change only swaps the component. Sized for 1920 x 1080; scale it from outside.
import QtQuick
import qs.modules.dashboard
import qs.services
import "clocks"
import "../../utils/LockStyles.js" as LockStyles

Item {
    id: root
    property string style: "digital"
    property date date: new Date()
    property color ink: Theme.text
    property color accentColor: Theme.accent
    property string fontFamily: "auto"
    property bool is12: false
    property bool showSeconds: false
    property bool showDate: true

    readonly property var pick: LockStyles.resolve(style)
    implicitWidth: loader.item ? loader.item.implicitWidth : 0
    implicitHeight: loader.item ? loader.item.implicitHeight : 0
    width: implicitWidth; height: implicitHeight

    Loader {
        id: loader
        sourceComponent: root.pick.file === "StackedClock" ? stacked : root.pick.file === "AnalogClock" ? analog
                       : root.pick.file === "WordClock" ? words : root.pick.file === "PosterClock" ? poster : root.pick.file === "HexClock" ? hexagons : root.pick.file === "HexDial" ? dial : digital
        anchors.centerIn: parent
    }
    Component { id: hexagons
        HexClock { date: root.date; ink: root.ink; accentColor: root.accentColor; fontFamily: root.fontFamily; is12: root.is12; showSeconds: root.showSeconds; showDate: root.showDate } }
    Component { id: dial
        HexDial { implicitWidth: width; implicitHeight: height; date: root.date } }
    Component { id: digital
        DigitalClock { date: root.date; ink: root.ink; accentColor: root.accentColor; fontFamily: root.fontFamily; is12: root.is12; showSeconds: root.showSeconds; showDate: root.showDate } }
    Component { id: stacked
        StackedClock { date: root.date; ink: root.ink; accentColor: root.accentColor; fontFamily: root.fontFamily; is12: root.is12; showSeconds: root.showSeconds; showDate: root.showDate } }
    Component { id: analog
        AnalogClock { date: root.date; ink: root.ink; accentColor: root.accentColor; fontFamily: root.fontFamily; is12: root.is12; showSeconds: root.showSeconds; showDate: root.showDate; face: root.pick.face } }
    Component { id: words
        WordClock { date: root.date; ink: root.ink; accentColor: root.accentColor; fontFamily: root.fontFamily; is12: root.is12; showSeconds: root.showSeconds; showDate: root.showDate; lang: root.pick.lang } }
    Component { id: poster
        PosterClock { date: root.date; ink: root.ink; accentColor: root.accentColor; fontFamily: root.fontFamily; is12: root.is12; showSeconds: root.showSeconds; showDate: root.showDate; variant: root.pick.variant } }
}
