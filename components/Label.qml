// Themed text. Use this instead of raw Text so typeface, colours and sizes stay consistent.
import QtQuick
import qs.services

Text {
    color: Theme.text
    font.family: Theme.font
    font.pixelSize: 13
    // Digits of equal width, so numbers that change don't jitter. It widens hyphens too, so not for text like "lock-in".
    font.features: /\w-/.test(text) ? ({}) : ({ "tnum": 1 })
    lineHeight: wrapMode === Text.NoWrap ? 1 : 1.15         // paragraphs need more air than single lines
    verticalAlignment: Text.AlignVCenter
}
