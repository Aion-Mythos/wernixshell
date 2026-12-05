// The lock screen's clock gallery for the login screen: digital, stacked, three analog faces, the word clock (English and
// Urdu) and three poster looks. It follows modules/lock/clocks in the shell, in one file, because the login screen runs
// outside the shell and cannot use its Theme or Label. Designed for 1920 x 1080; the caller scales it.
import QtQuick
import QtQuick.Shapes
import "WordClock.js" as Words

Item {
    id: clock
    property string style: "poster"            // digital | stacked | analogMinimal | analogClassic | analogNumbered | wordEn | wordUr | posterSolid | posterOutline | posterSerif | poster (the old default)
    property date date: new Date()
    property color ink: "#E4EAEE"
    property color accent: "#9EB9CB"
    property bool is12: false
    property bool showDate: true
    property string sub: "Montserrat"          // the fonts the theme loads
    property string serif: "Instrument Serif"
    // QML fonts have no `families` list (not even in Qt 6.12): pick the first installed Arabic-script font by hand
    readonly property string urduFamily: {
        const have = Qt.fontFamilies();
        for (const f of ["Noto Nastaliq Urdu", "Noto Naskh Arabic", "Noto Sans Arabic"])
            if (have.indexOf(f) >= 0) return f;
        return "Noto Sans";
    }
    property string poster: "Syncopate"

    readonly property string hh: is12 ? Qt.formatTime(date, "h AP").split(" ")[0] : Qt.formatTime(date, "HH")
    readonly property string mm: Qt.formatTime(date, "mm")
    readonly property bool analog: style.indexOf("analog") === 0
    readonly property bool words: style === "wordEn" || style === "wordUr"
    readonly property bool posters: style === "posterSolid" || style === "posterOutline" || style === "posterSerif"
    readonly property string dateText: Qt.formatDate(date, "dddd, d MMMM")
    implicitWidth: loader.implicitWidth; implicitHeight: loader.implicitHeight
    width: implicitWidth; height: implicitHeight

    Item {
        id: loader
        anchors.centerIn: parent
        implicitWidth: analog ? 380 : words ? 900 : posters ? posterCol.implicitWidth : Math.max(digital.visible ? digital.implicitWidth : 0, stack.visible ? stack.implicitWidth : 0, big.visible ? big.implicitWidth : 0, 1)
        implicitHeight: analog ? 450 : words ? wordCol.implicitHeight : posters ? posterCol.implicitHeight : Math.max(digital.visible ? digital.implicitHeight : 0, stack.visible ? stack.implicitHeight : 0, big.visible ? big.implicitHeight : 0, 1)
        width: implicitWidth; height: implicitHeight

        // digital
        Column { id: digital; visible: clock.style === "digital"; anchors.centerIn: parent; spacing: 6
            Row { anchors.horizontalCenter: parent.horizontalCenter; spacing: 6
                Text { id: h1; text: clock.hh; color: clock.ink; font.family: clock.sub; font.weight: Font.Light; font.pixelSize: 220 }
                Text { text: ":"; color: clock.accent; anchors.verticalCenter: h1.verticalCenter; anchors.verticalCenterOffset: -14; font.family: clock.sub; font.weight: Font.Light; font.pixelSize: 190 }
                Text { text: clock.mm; color: clock.ink; font.family: clock.sub; font.weight: Font.Light; font.pixelSize: 220 }
                Text { visible: clock.is12; text: Qt.formatTime(clock.date, "AP"); color: clock.ink; opacity: 0.7; anchors.verticalCenter: h1.verticalCenter; font.family: clock.sub; font.pixelSize: 34 } }
            Text { visible: clock.showDate; anchors.horizontalCenter: parent.horizontalCenter; text: clock.dateText; color: clock.ink; opacity: 0.8; font.family: clock.sub; font.pixelSize: 34; font.letterSpacing: 2 } }

        // stacked, and the old "poster" default (weekday, date, time)
        Column { id: stack; visible: clock.style === "stacked"; anchors.centerIn: parent; spacing: -28
            Text { anchors.horizontalCenter: parent.horizontalCenter; text: clock.hh; color: clock.accent; font.family: clock.sub; font.weight: Font.Medium; font.pixelSize: 250 }
            Text { anchors.horizontalCenter: parent.horizontalCenter; text: clock.mm; color: clock.ink; font.family: clock.sub; font.weight: Font.Medium; font.pixelSize: 250 }
            Item { anchors.horizontalCenter: parent.horizontalCenter; width: 120; height: 44; Rectangle { anchors.horizontalCenter: parent.horizontalCenter; y: -2; width: 120; height: 2; color: clock.accent } }
            Text { visible: clock.showDate; anchors.horizontalCenter: parent.horizontalCenter; text: Qt.formatDate(clock.date, "ddd d MMM").toUpperCase(); color: clock.ink; opacity: 0.75; font.family: clock.sub; font.pixelSize: 26; font.letterSpacing: 6 } }
        Column { id: big; visible: !(clock.analog || clock.words || clock.posters || clock.style === "digital" || clock.style === "stacked"); anchors.centerIn: parent; spacing: 26
            Text { anchors.horizontalCenter: parent.horizontalCenter; text: Qt.formatDate(clock.date, "dddd").toUpperCase(); color: clock.ink; opacity: 0.92; font.family: clock.poster; font.bold: true; font.pixelSize: 72; font.letterSpacing: 28 }
            Text { anchors.horizontalCenter: parent.horizontalCenter; text: Qt.formatDate(clock.date, "d MMMM, yyyy").toUpperCase(); color: clock.ink; opacity: 0.78; font.family: clock.sub; font.pixelSize: 22; font.letterSpacing: 7 }
            Text { anchors.horizontalCenter: parent.horizontalCenter; text: "-  " + clock.hh + ":" + clock.mm + (clock.is12 ? " " + Qt.formatTime(clock.date, "AP") : "") + "  -"; color: clock.accent; font.family: clock.sub; font.pixelSize: 30; font.letterSpacing: 5 } }

        // analog
        Item { id: dial; visible: clock.analog; width: 380; height: 380; anchors.horizontalCenter: parent.horizontalCenter; y: 0
            readonly property real r: 190
            readonly property real secs: clock.date.getSeconds()
            readonly property real mins: clock.date.getMinutes() + secs / 60
            readonly property real hrs: (clock.date.getHours() % 12) + mins / 60
            Rectangle { anchors.fill: parent; radius: width / 2; color: Qt.rgba(0, 0, 0, 0.3); border.width: 2; border.color: Qt.rgba(clock.ink.r, clock.ink.g, clock.ink.b, 0.45) }
            Repeater { model: clock.style === "analogClassic" ? 60 : 12
                Item { required property int index; anchors.fill: parent; rotation: index * (clock.style === "analogClassic" ? 6 : 30)
                       visible: clock.style !== "analogNumbered" || index % 3 !== 0
                       Rectangle { readonly property bool major: clock.style !== "analogClassic" || index % 5 === 0
                                   x: dial.r - width / 2; y: 12; width: major ? 4 : 2; height: major ? 22 : 11; radius: width / 2
                                   color: major ? clock.accent : Qt.rgba(clock.ink.r, clock.ink.g, clock.ink.b, 0.4) } } }
            Repeater { model: clock.style === "analogNumbered" ? 12 : 0
                Text { required property int index; readonly property real ang: (index + 1) * Math.PI / 6
                       x: dial.r + Math.sin(ang) * (dial.r - 44) - width / 2; y: dial.r - Math.cos(ang) * (dial.r - 44) - height / 2
                       text: index + 1; color: (index + 1) % 3 === 0 ? clock.accent : clock.ink; font.family: clock.sub; font.weight: Font.Medium; font.pixelSize: 34 } }
            Rectangle { x: dial.r - width / 2; y: dial.r - height; width: 10; height: dial.r * 0.5; radius: 5; color: clock.ink; transformOrigin: Item.Bottom; rotation: dial.hrs * 30 }
            Rectangle { x: dial.r - width / 2; y: dial.r - height; width: 7; height: dial.r * 0.74; radius: 3.5; color: clock.ink; transformOrigin: Item.Bottom; rotation: dial.mins * 6 }
            Rectangle { visible: clock.style === "analogClassic"; x: dial.r - width / 2; y: dial.r - height; width: 3; height: dial.r * 0.86; radius: 1.5; color: clock.accent; transformOrigin: Item.Bottom; rotation: dial.secs * 6 }
            Rectangle { anchors.centerIn: parent; width: 18; height: 18; radius: 9; color: clock.accent }
        }
        Text { visible: clock.analog && clock.showDate; anchors { horizontalCenter: parent.horizontalCenter; top: dial.bottom; topMargin: 26 }
               text: clock.dateText; color: clock.ink; opacity: 0.8; font.family: clock.sub; font.pixelSize: 28; font.letterSpacing: 2 }

        // words
        Column { id: wordCol; visible: clock.words; width: parent.width; anchors.centerIn: parent; spacing: 22
            Text { width: parent.width; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.WordWrap; color: clock.ink
                   text: Words.phrase(clock.date, clock.style === "wordUr" ? "ur" : "en")
                   font.family: clock.style === "wordUr" ? clock.urduFamily : clock.serif
                   font.italic: clock.style !== "wordUr"; font.pixelSize: clock.style === "wordUr" ? 104 : 116
                   lineHeight: clock.style === "wordUr" ? 1.35 : 1.0 }
            Text { visible: clock.showDate; anchors.horizontalCenter: parent.horizontalCenter; text: clock.dateText; color: clock.ink; opacity: 0.75; font.family: clock.sub; font.pixelSize: 30; font.letterSpacing: 3 } }

        // posters
        Column { id: posterCol; visible: clock.posters; anchors.centerIn: parent; spacing: clock.style === "posterSerif" ? -70 : -50
            Repeater { model: [clock.hh, clock.mm]
                Item { id: pl; required property string modelData; required property int index
                       anchors.horizontalCenter: parent.horizontalCenter
                       readonly property string fam: clock.style === "posterSerif" ? clock.serif : clock.poster
                       readonly property int px: clock.style === "posterSerif" ? 340 : 300
                       width: Math.max(tm.width, 10); height: tm.height * 0.82
                       TextMetrics { id: tm; text: "00"; font.family: pl.fam; font.pixelSize: pl.px; font.bold: clock.style !== "posterSerif" }
                       Text { visible: clock.style !== "posterOutline"; anchors.centerIn: parent; text: pl.modelData; color: clock.ink
                              font.family: pl.fam; font.pixelSize: pl.px; font.bold: clock.style !== "posterSerif"; font.italic: clock.style === "posterSerif" }
                       Shape { visible: clock.style === "posterOutline"; anchors.fill: parent
                               ShapePath { strokeColor: pl.index === 0 ? clock.accent : clock.ink; strokeWidth: 3; fillColor: Qt.rgba(clock.ink.r, clock.ink.g, clock.ink.b, 0.06); joinStyle: ShapePath.RoundJoin
                                           PathText { x: (pl.width - tm.width) / 2; y: -tm.height * 0.1; text: pl.modelData; font.family: pl.fam; font.pixelSize: pl.px; font.bold: true } } } } }
            Text { visible: clock.showDate; anchors.horizontalCenter: parent.horizontalCenter; topPadding: 40; text: Qt.formatDate(clock.date, "dddd  •  d MMMM").toUpperCase()
                   color: clock.ink; opacity: 0.8; font.family: clock.sub; font.weight: Font.Medium; font.pixelSize: 26; font.letterSpacing: 8 } }
    }
}
