// Who is locked out: your face in a hexagon, "Good evening" and your name, and an optional line of your own text.
// Each part is switched in Settings > Lock Screen > Profile. The face is ~/.face (a person icon when there is none).
import QtQuick
import Quickshell
import qs.components
import qs.config
import qs.services

Column {
    id: profile
    property real s: 1
    property date date: new Date()
    readonly property string name: Settings.lock.displayName !== "" ? Settings.lock.displayName : Quickshell.env("USER")
    readonly property string greeting: { const h = date.getHours(); return h < 5 ? "Good night" : h < 12 ? "Good morning" : h < 18 ? "Good afternoon" : "Good evening"; }
    spacing: 8 * s
    visible: Settings.lock.showProfile

    HexAvatar { anchors.horizontalCenter: parent.horizontalCenter; size: 120 * profile.s; source: "file://" + Paths.home + "/.face" }
    Label { visible: Settings.lock.greeting; anchors.horizontalCenter: parent.horizontalCenter; text: profile.greeting + ","
            color: Theme.accent; font.family: Theme.fontSub; font.pixelSize: 14 * profile.s; font.letterSpacing: 4 * profile.s; font.capitalization: Font.AllUppercase }
    Label { anchors.horizontalCenter: parent.horizontalCenter; text: profile.name; font.family: Theme.fontSub; font.weight: Font.Medium; font.pixelSize: 30 * profile.s }
    Label { visible: Settings.lock.message !== ""; anchors.horizontalCenter: parent.horizontalCenter; width: 520 * profile.s
            horizontalAlignment: Text.AlignHCenter; wrapMode: Text.WordWrap; maximumLineCount: 2; elide: Text.ElideRight
            text: Settings.lock.message; color: Theme.textDim; font.family: Theme.fontSerif; font.italic: true; font.pixelSize: 20 * profile.s }
}
