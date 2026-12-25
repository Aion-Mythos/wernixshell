// An empty state: a big icon, a title and one line of explanation, left aligned.
//   StatusPage { icon: "wifi_off"; title: "No Wi-Fi adapter"; description: "Plug in a wireless adapter to see networks." }
import QtQuick
import qs.components
import qs.services

Item {
    id: page
    property string icon
    property string title
    property string description
    width: parent?.width ?? 400
    height: col.implicitHeight + 72

    Column {
        id: col
        x: 16; y: 36
        width: Math.min(parent.width - 32, 420)
        spacing: 10
        Icon { text: page.icon; size: 64; color: Theme.accent }
        Label { width: parent.width; text: page.title; font.family: Theme.fontTitle; font.pixelSize: 22; wrapMode: Text.WordWrap }
        Label { width: parent.width; text: page.description; color: Theme.textDim; wrapMode: Text.WordWrap }
    }
}
