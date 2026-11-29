// A tiny mock desktop drawn with the CURRENT theme colours: bar, launcher card and a notification.
// It updates live when you pick another theme, so you see the effect before closing the window.
import QtQuick
import qs.components
import qs.services

Rectangle {
    id: mock
    height: 190
    radius: Theme.radius(12)
    color: Theme.c("surfaceContainerLowest")             // the "desktop" behind everything
    border { width: Theme.borderWidth; color: Theme.outline }
    Behavior on color { ColorAnimation { duration: Theme.dur(200) } }

    Rectangle {                                          // top bar
        x: 1; y: 1; width: parent.width - 2; height: 20; radius: Theme.radius(11)
        color: Theme.background
        Row { x: 10; anchors.verticalCenter: parent.verticalCenter; spacing: 5
            Rectangle { width: 14; height: 6; radius: 3; color: Theme.accent }
            Repeater { model: 4; Rectangle { required property int index; width: 6; height: 6; radius: 3; color: index === 0 ? Theme.textDim : Theme.outline } }
        }
        Label { anchors.centerIn: parent; text: "12:30"; font.pixelSize: 10 }
        Row { anchors { right: parent.right; rightMargin: 10; verticalCenter: parent.verticalCenter } spacing: 6
            Rectangle { width: 22; height: 8; radius: 4; color: Theme.surface }
            Rectangle { width: 22; height: 8; radius: 4; color: Theme.surface }
        }
    }

    Rectangle {                                          // launcher card
        anchors { horizontalCenter: parent.horizontalCenter; top: parent.top; topMargin: 34 }
        width: parent.width * 0.5; height: 120; radius: Theme.radius(12)
        color: Theme.background
        border { width: Theme.borderWidth; color: Theme.outline }
        Rectangle { x: 10; y: 10; width: parent.width - 20; height: 16; radius: Theme.radius(8); color: Theme.surfaceHigh }
        Row { x: 10; y: 36; spacing: 8
            Repeater {
                model: [Theme.accent, Theme.c("secondary"), Theme.c("tertiary"), Theme.error]
                Rectangle { required property color modelData; required property int index
                            width: 34; height: 34; radius: Theme.radius(8); color: Theme.surface
                            border { width: index === 0 ? 1 : 0; color: Theme.accent }
                            Rectangle { anchors.centerIn: parent; width: 18; height: 18; radius: 5; color: modelData } }
            }
        }
        Rectangle { x: 10; y: 84; width: parent.width * 0.5; height: 6; radius: 3; color: Theme.text }
        Rectangle { x: 10; y: 98; width: parent.width * 0.35; height: 5; radius: 3; color: Theme.textDim }
    }

    Rectangle {                                          // notification popup
        anchors { right: parent.right; rightMargin: 12; top: parent.top; topMargin: 34 }
        width: 96; height: 44; radius: Theme.radius(8)
        color: Theme.background
        border { width: Theme.borderWidth; color: Theme.outline }
        Rectangle { x: 8; y: 9; width: 40; height: 5; radius: 3; color: Theme.accent }
        Rectangle { x: 8; y: 20; width: 70; height: 5; radius: 3; color: Theme.text }
        Rectangle { x: 8; y: 30; width: 52; height: 4; radius: 2; color: Theme.textDim }
    }
}
