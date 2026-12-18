// An empty state in the style of GNOME's status pages: a big dim icon, a title and one line of explanation.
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
        anchors { horizontalCenter: parent.horizontalCenter; top: parent.top; topMargin: 36 }
        width: Math.min(parent.width - 48, 360)
        spacing: 8
        Icon { anchors.horizontalCenter: parent.horizontalCenter; text: page.icon; size: 64; color: Theme.textDim; opacity: 0.55 }
        Item { width: 1; height: 6 }
        Label { width: parent.width; horizontalAlignment: Text.AlignHCenter; text: page.title; font.pixelSize: 18; font.weight: Font.DemiBold; wrapMode: Text.WordWrap }
        Label { width: parent.width; horizontalAlignment: Text.AlignHCenter; text: page.description; color: Theme.textDim; font.pixelSize: 13; wrapMode: Text.WordWrap }
    }
}
