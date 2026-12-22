// Text with some characters picked out in the accent colour and a heavier weight: the letters a search matched.
//   HighlightText { text: "annual-report.pdf"; hits: [[7, 10]] }     (hits are [start, end) character ranges)
// The text is escaped before it becomes rich text, so file names with < or & are safe.
import QtQuick
import qs.services
import "../utils/QuickMatch.js" as Match

Text {
    property var hits: []
    property string plain: ""
    text: ""
    textFormat: Text.StyledText
    color: Theme.text
    font.family: Theme.font
    font.pixelSize: 14
    verticalAlignment: Text.AlignVCenter
    elide: Text.ElideRight
    // `plain` is the text to show; the rich version is made from it.
    onPlainChanged: text = Match.markup(plain, hits, String(Theme.accent))
    onHitsChanged: text = Match.markup(plain, hits, String(Theme.accent))
    Connections { target: Theme; function onAccentChanged() { text = Match.markup(plain, hits, String(Theme.accent)); } }
    Component.onCompleted: text = Match.markup(plain, hits, String(Theme.accent))
}
