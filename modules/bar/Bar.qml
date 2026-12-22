// The bar: one PanelWindow per screen, pinned to an edge (top, bottom, left or right). Its thickness is a setting
// (Theme.barHeight); the contents are laid out for a 36 px bar and scaled to fit, so everything grows together.
// Three layouts: the horizontal one (islands, pill, ... ), the "dock" (everything in one centred capsule), and the
// vertical one used when the bar is on the left or right.
import QtQuick
import Quickshell
import qs.config
import qs.services

PanelWindow {
    id: bar
    readonly property bool vertical: Theme.barVertical
    anchors {
        top: vertical || !Theme.barAtBottom; bottom: vertical || Theme.barAtBottom
        left: !vertical || Theme.barPosition === "left"; right: !vertical || Theme.barPosition === "right"
    }
    // Reserves that space (exclusive zone): the bar's height when horizontal, its width when vertical.
    implicitHeight: vertical ? 0 : Theme.barHeight
    implicitWidth: vertical ? Theme.barHeight : 0
    color: "transparent"                             // the islands draw the bar; the gaps between them show the desktop

    Item {
        id: barArea
        readonly property real iy: Settings.bar.style === "tabs" ? (Theme.barAtBottom ? 4 : 0) : 2     // tabs touch the screen edge
        readonly property real unit: Theme.barHeight / 36
        width: bar.vertical ? 36 : bar.width / unit                 // layout size in "36 px bar" units
        height: bar.vertical ? bar.height / unit : 36
        scale: unit
        transformOrigin: Item.TopLeft

        Loader {
            anchors.fill: parent
            sourceComponent: bar.vertical ? verticalLayout : Settings.bar.style === "dock" ? dockLayout : horizontalLayout
        }
    }

    // ---- Horizontal: islands, pill, glass, ... ----
    Component { id: horizontalLayout
        Item {
        // One backing for the whole bar in every style except "islands" (a capsule per group) and "transparent" (nothing).
        //   pill: floating capsule. straight: edge to edge. floating: a rounded slab set in from the edges.
        //   outline: just a rim. line: a single thin line on the screen edge. fade: solid at the edge, fading inward.
        //   glass: the pill with the dashboard's light rim and sheen. neon: an accent-coloured rim.
        //   tabs: islands attached to the screen edge. notch: only the centre island is drawn.
        Item {
            id: backing
            readonly property string style: Settings.bar.style
            readonly property bool edgeBottom: Theme.barAtBottom
            visible: ["pill", "straight", "floating", "outline", "line", "fade", "glass", "neon"].indexOf(style) >= 0
            anchors.fill: parent
            Rectangle {      // the body
                id: body
                readonly property bool capsule: backing.style === "pill" || backing.style === "glass" || backing.style === "outline" || backing.style === "neon"
                x: capsule ? 6 : backing.style === "floating" ? 14 : 0
                y: capsule ? 2 : backing.style === "floating" ? 3 : 0
                width: parent.width - 2 * x
                height: capsule ? 32 : backing.style === "floating" ? 30 : 36
                radius: capsule ? height / 2 : backing.style === "floating" ? Theme.radius(10) : 0
                visible: backing.style !== "line"
                color: backing.style === "outline" || backing.style === "neon" ? "transparent" : backing.style === "fade" ? "transparent" : Theme.panel
                border { width: backing.style === "neon" ? 2 : backing.style === "pill" || backing.style === "floating" || backing.style === "glass" || backing.style === "outline" ? Theme.borderWidth + (backing.style === "outline" ? 1 : 0) : 0
                         color: backing.style === "neon" ? Theme.accent : backing.style === "glass" ? Qt.alpha(Theme.text, 0.12) : Theme.outline }
                gradient: backing.style === "fade" ? fadeGradient : null
                Gradient {
                    id: fadeGradient
                    GradientStop { position: 0; color: backing.edgeBottom ? "transparent" : Theme.panel }
                    GradientStop { position: 1; color: backing.edgeBottom ? Theme.panel : "transparent" }
                }
                Rectangle {   // glass sheen: light at the top, fading out
                    visible: backing.style === "glass"
                    anchors { fill: parent; margins: 1 }
                    radius: parent.radius - 1
                    gradient: Gradient { GradientStop { position: 0; color: Qt.alpha(Theme.text, 0.08) } GradientStop { position: 0.6; color: "transparent" } }
                }
                Rectangle { visible: backing.style === "straight"; anchors { left: parent.left; right: parent.right; bottom: parent.bottom } height: Theme.borderWidth; color: Theme.outline }
            }
            Rectangle {      // "line": one accent hairline along the screen edge
                visible: backing.style === "line"
                anchors { left: parent.left; right: parent.right; top: backing.edgeBottom ? undefined : parent.top; bottom: backing.edgeBottom ? parent.bottom : undefined }
                height: 2; color: Qt.alpha(Theme.accent, 0.7)
            }
        }

        // Left island: launcher, wallpaper, workspaces.
        Island {
            id: left
            x: 8; y: barArea.iy
            LauncherButton { flat: true }
            WallpaperButton { flat: true }
            Workspaces { anchors.verticalCenter: parent.verticalCenter }
        }

        // Centre island: the clock, which grows into the dashboard.
        Island {
            anchors.horizontalCenter: parent.horizontalCenter
            y: barArea.iy
            centre: true
            padding: 12; spacing: 12
            Clock { id: barClock; anchors.verticalCenter: parent.verticalCenter; ClockAnchor { clock: barClock } }
        }

        // Right: the tray, battery, notifications and the settings button. Wi-Fi, volume and brightness are not here:
        // Wi-Fi is in the settings menu, and volume and brightness are in the popup on the right edge of the screen.
        Island {
            anchors.right: parent.right; anchors.rightMargin: 8
            y: barArea.iy
            Tray {}
            BatteryIndicator { flat: true }
            NotifButton { flat: true }
            SettingsButton {}
        }
        }
    }

    // ---- Dock: everything in one centred capsule ----
    Component { id: dockLayout
        Item {
            Island {
                forced: true
                anchors.horizontalCenter: parent.horizontalCenter
                y: 2
                padding: 14; spacing: 12
                LauncherButton { flat: true }
                WallpaperButton { flat: true }
                Workspaces { anchors.verticalCenter: parent.verticalCenter }
                Clock { id: barClock; anchors.verticalCenter: parent.verticalCenter; ClockAnchor { clock: barClock } }
                Tray {}
                BatteryIndicator { flat: true }
                NotifButton { flat: true }
                SettingsButton {}
            }
        }
    }

    // ---- Vertical: a column down the left or right edge. "islands", "tabs" and "notch" give each group its own
    // capsule; "transparent" draws nothing; every other style is one tall capsule. ----
    Component { id: verticalLayout
        Item {
            readonly property string style: Settings.bar.style
            readonly property bool groups: style === "islands" || style === "tabs" || style === "notch"
            Rectangle {      // the single backing
                visible: !parent.groups && parent.style !== "transparent"
                x: 2; y: 4; width: 32; height: parent.height - 8
                radius: 16; color: Theme.panel
                border { width: Theme.borderWidth; color: parent.style === "neon" ? Theme.accent : Theme.outline }
            }
            Column {         // top: launcher, wallpaper, workspaces
                x: 2; y: 4; width: 32
                spacing: 6
                VGroup { LauncherButton { flat: true; anchors.horizontalCenter: parent.horizontalCenter }
                         WallpaperButton { flat: true; anchors.horizontalCenter: parent.horizontalCenter }
                         VerticalWorkspaces { anchors.horizontalCenter: parent.horizontalCenter } }
            }
            VGroup {         // middle: the clock
                x: 2; anchors.verticalCenter: parent.verticalCenter
                VerticalClock { anchors.horizontalCenter: parent.horizontalCenter }
            }
            VGroup {         // bottom: tray, battery, notifications, settings
                x: 2; y: parent.height - height - 4
                Tray { vertical: true; anchors.horizontalCenter: parent.horizontalCenter }
                BatteryIndicator { flat: true; compact: true; anchors.horizontalCenter: parent.horizontalCenter }
                NotifButton { flat: true; compact: true; anchors.horizontalCenter: parent.horizontalCenter }
                SettingsButton { anchors.horizontalCenter: parent.horizontalCenter }
            }
        }
    }
}
