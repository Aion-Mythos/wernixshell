// A small picture of the bar for the Bar page: the chosen position, style and size on a miniature desktop. It is a
// schematic (three clusters of icons), drawn with the same colours and corner rounding as the real bar, and it follows
// every change at once. The real bar lives in modules/bar.
import QtQuick
import qs.components
import qs.config
import qs.services

Item {
    id: root
    implicitWidth: 480; implicitHeight: 270
    readonly property string style: Settings.bar.style
    readonly property bool vert: Theme.barVertical
    readonly property bool atBottom: Theme.barAtBottom
    readonly property real bh: Settings.bar.height
    readonly property bool groups: style === "islands" || style === "tabs" || style === "notch"
    readonly property bool dock: style === "dock"
    readonly property bool single: !groups && !dock && style !== "transparent"
    readonly property bool capsuleBody: style === "pill" || style === "glass" || style === "outline" || style === "neon"

    Rectangle {
        id: frame
        anchors.fill: parent
        radius: Theme.radius(14); color: Theme.surfaceHigh; clip: true
        Image {
            anchors.fill: parent
            source: Wallpapers.current !== "" && !Wallpapers.isVideo(Wallpapers.current) ? "file://" + Wallpapers.current : ""
            fillMode: Image.PreserveAspectCrop; sourceSize: Qt.size(960, 540); asynchronous: true
        }
        Rectangle { anchors.fill: parent; color: Theme.background; opacity: 0.35 }

        Item {                                                    // the miniature screen: 800 x 450, shrunk to fit
            id: screen
            width: 800; height: 450
            scale: frame.width / 800
            transformOrigin: Item.TopLeft

            Rectangle {                                           // one backing for the whole bar
                visible: root.single
                x: root.vert ? (Theme.barPosition === "left" ? 2 : screen.width - root.bh + 2) : (root.capsuleBody ? 6 : root.style === "floating" ? 14 : 0)
                y: root.vert ? 4 : (root.atBottom ? screen.height - root.bh + (root.capsuleBody ? 2 : root.style === "floating" ? 3 : 0) : (root.capsuleBody ? 2 : root.style === "floating" ? 3 : 0))
                width: root.vert ? root.bh - 4 : screen.width - 2 * x
                height: root.vert ? screen.height - 8 : (root.capsuleBody ? root.bh - 4 : root.style === "floating" ? root.bh - 6 : root.bh)
                radius: root.vert ? width / 2 : root.capsuleBody ? height / 2 : root.style === "floating" ? Theme.radius(10) : 0
                color: root.style === "outline" || root.style === "neon" || root.style === "line" ? "transparent" : Theme.panel
                border { width: root.style === "neon" ? 2 : root.style === "line" ? 0 : Theme.borderWidth; color: root.style === "neon" ? Theme.accent : Theme.outline }
                gradient: root.style === "fade" ? fadeGradient : null
                Gradient { id: fadeGradient
                    GradientStop { position: 0; color: root.atBottom ? "transparent" : Theme.panel }
                    GradientStop { position: 1; color: root.atBottom ? Theme.panel : "transparent" } }
            }
            Rectangle {                                           // "line": one accent hairline on the screen edge
                visible: root.style === "line"
                x: root.vert ? (Theme.barPosition === "left" ? 0 : screen.width - 2) : 0
                y: root.vert ? 0 : (root.atBottom ? screen.height - 2 : 0)
                width: root.vert ? 2 : screen.width; height: root.vert ? screen.height : 2
                color: Qt.alpha(Theme.accent, 0.7)
            }

            // The three clusters. Horizontal: left, centre, right. Vertical: top, middle, bottom.
            BarPreviewGroup {
                items: ["apps", "image", "text:1 2 3"]; vertical: root.vert; capsule: root.groups && root.style !== "notch"
                visible: !root.dock
                x: root.vert ? (Theme.barPosition === "left" ? 6 : screen.width - root.bh + 6) : 8
                y: root.vert ? 8 : (root.atBottom ? screen.height - root.bh + 5 : 5)
            }
            BarPreviewGroup {
                items: root.vert ? ["text:12", "text:34"] : ["text:12:34"]; vertical: root.vert; capsule: root.groups
                visible: !root.dock
                x: root.vert ? (Theme.barPosition === "left" ? 6 : screen.width - root.bh + 6) : (screen.width - width) / 2
                y: root.vert ? (screen.height - height) / 2 : (root.atBottom ? screen.height - root.bh + 5 : 5)
            }
            BarPreviewGroup {
                items: ["battery_full", "notifications", "settings"]; vertical: root.vert; capsule: root.groups && root.style !== "notch"
                visible: !root.dock
                x: root.vert ? (Theme.barPosition === "left" ? 6 : screen.width - root.bh + 6) : screen.width - width - 8
                y: root.vert ? screen.height - height - 8 : (root.atBottom ? screen.height - root.bh + 5 : 5)
            }
            BarPreviewGroup {                                     // the dock: everything in one centred capsule
                visible: root.dock
                items: ["apps", "image", "text:1 2 3", "text:12:34", "battery_full", "notifications", "settings"]; vertical: root.vert; capsule: true
                x: root.vert ? (Theme.barPosition === "left" ? 6 : screen.width - root.bh + 6) : (screen.width - width) / 2
                y: root.vert ? (screen.height - height) / 2 : (root.atBottom ? screen.height - root.bh + 5 : 5)
            }
        }
    }
    Rectangle { anchors.fill: parent; radius: Theme.radius(14); color: "transparent"; border { width: 1; color: Qt.alpha(Theme.text, 0.18) } }
}
