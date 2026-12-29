// A tiny mock desktop drawn with the CURRENT theme colours: the rail, its drawer and a notification.
// It updates live when you pick another theme, so you see the effect before closing the window.
import QtQuick
import qs.components
import qs.services

Rectangle {
    id: mock
    height: 190
    color: Theme.c("surfaceContainerLowest")             // the "desktop" behind everything
    Behavior on color { ColorAnimation { duration: Theme.dur(200); easing.type: Theme.ease } }

    Rectangle {                                          // the rail
        id: rail
        width: 24; height: parent.height; color: Theme.accent
        Hex { size: 14; x: 6; y: 8; fill: Theme.textOnAccent }
        Column { x: 8; anchors.verticalCenter: parent.verticalCenter; spacing: 6
            Repeater { model: 4; Rectangle { required property int index; width: 8; height: index === 0 ? 20 : 8; color: Qt.alpha(Theme.textOnAccent, index === 0 ? 1 : 0.5) } }
        }
    }

    CutShape {                                           // the drawer
        x: rail.width; width: parent.width * 0.34; height: parent.height
        topRight: 20; bottomRight: 20
        fill: Theme.panel
        Label { x: 12; y: 12; text: "12:30"; font.family: Theme.fontTitle; font.pixelSize: 28 }
        Rectangle { x: 12; y: 58; width: parent.width - 24; height: 30; color: Theme.accent }
        Column { x: 12; y: 100; spacing: 8
            Repeater {
                model: [Theme.text, Theme.textDim, Theme.c("secondary"), Theme.c("tertiary"), Theme.error]
                Rectangle { required property color modelData; required property int index; width: 140 - index * 14; height: 8; color: modelData }
            }
        }
    }

    CutShape {                                           // a notification
        anchors { right: parent.right; rightMargin: 14; top: parent.top; topMargin: 14 }
        width: 110; height: 48; topRight: 12
        fill: Theme.surfaceHigh
        Rectangle { x: 8; y: 10; width: 40; height: 6; color: Theme.accent }
        Rectangle { x: 8; y: 23; width: 78; height: 5; color: Theme.text }
        Rectangle { x: 8; y: 34; width: 56; height: 5; color: Theme.textDim }
    }
}
