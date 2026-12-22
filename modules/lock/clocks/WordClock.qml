// Word clock: the time as a sentence, to the nearest five minutes ("twenty past eleven"), in English or in Urdu.
// The words come from utils/WordClock.js. Urdu is set right to left in an Arabic-script font; see docs/DEPENDENCIES.md.
import QtQuick
import qs.components
import qs.services
import "../../../utils/WordClock.js" as Words

Column {
    id: clock
    property date date: new Date()
    property color ink: Theme.text
    property color accentColor: Theme.accent
    property string fontFamily: "auto"
    property bool is12: false
    property bool showSeconds: false
    property bool showDate: true
    property string lang: "en"                             // "en" | "ur"
    readonly property bool urdu: lang === "ur"
    readonly property string phrase: Words.phrase(date, lang)
    readonly property var words: phrase.split(" ")
    // QML fonts have no `families` list (Qt 6.12 does not know font.families), so the first installed Arabic-script
    // font is chosen by hand; anything else falls back through fontconfig.
    readonly property string urduFamily: {
        const have = Qt.fontFamilies();
        for (const f of ["Noto Nastaliq Urdu", "Noto Naskh Arabic", "Noto Sans Arabic"])
            if (have.indexOf(f) >= 0) return f;
        return "Noto Sans";
    }

    spacing: 22
    width: 900
    // Each word on its own line is too tall; the sentence wraps by itself. The last word (the hour) takes the accent colour.
    Text {
        id: line
        width: parent.width
        horizontalAlignment: Text.AlignHCenter
        wrapMode: Text.WordWrap
        textFormat: Text.RichText
        lineHeight: clock.urdu ? 1.35 : 1.0
        text: clock.words.map((w, i) => "<span style=\"color:" + (i === clock.words.length - 1 && !clock.urdu ? clock.accentColor : clock.ink) + "\">" + w + "</span>").join(" ")
        font.family: clock.urdu ? clock.urduFamily : (clock.fontFamily === "auto" ? Theme.fontSerif : clock.fontFamily)
        font.pixelSize: clock.urdu ? 104 : 116
        font.weight: Font.Normal
        font.italic: !clock.urdu && clock.fontFamily === "auto"
    }
    Label {
        visible: clock.showDate
        anchors.horizontalCenter: parent.horizontalCenter
        text: Qt.formatDate(clock.date, "dddd, d MMMM"); font.family: Theme.fontSub; font.weight: Font.Medium
        font.pixelSize: 30; font.letterSpacing: 3; color: Qt.alpha(clock.ink, 0.75)
    }
}
