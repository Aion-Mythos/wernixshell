// Which system this is (/etc/os-release): its name and logo, with a penguin when it has no logo.
pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import "../utils/OsRelease.js" as OsRelease

Singleton {
    id: root
    property var release: ({ name: "Linux", logo: "" })
    readonly property string name: release.name
    readonly property string logo: (release.logo !== "" ? Quickshell.iconPath(release.logo, true) : "") || Quickshell.shellPath("assets/linux.svg")
    FileView {
        path: "/etc/os-release"
        onLoaded: root.release = OsRelease.parse(text())
    }
}
