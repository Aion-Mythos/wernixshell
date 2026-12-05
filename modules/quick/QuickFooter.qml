// The strip at the bottom of Quick: what the keys do for the selected result, and (subtly) how long the file search took.
import QtQuick
import qs.components
import qs.services
import "../../utils/QuickMatch.js" as Match

Item {
    id: footer
    property var item: null
    property var status: null                  // wernixd status, for the file count
    property real tookUs: -1
    property bool showTiming: true
    height: 40

    Rectangle { width: parent.width; height: 1; color: Theme.outline }
    Row {
        x: 16; anchors.verticalCenter: parent.verticalCenter; anchors.verticalCenterOffset: 1
        spacing: 16
        Row {
            visible: footer.item !== null && (footer.item.actions?.length ?? 0) > 0
            spacing: 6
            QuickKey { icon: "keyboard_return"; anchors.verticalCenter: parent.verticalCenter }
            Label { anchors.verticalCenter: parent.verticalCenter; text: footer.item?.actions?.[0]?.label ?? ""; color: Theme.textDim; font.pixelSize: 12 }
        }
        Row {
            visible: (footer.item?.actions?.length ?? 0) > 1
            spacing: 6
            QuickKey { text: "Ctrl"; anchors.verticalCenter: parent.verticalCenter }
            QuickKey { icon: "keyboard_return"; anchors.verticalCenter: parent.verticalCenter }
            Label { anchors.verticalCenter: parent.verticalCenter; text: footer.item?.actions?.[1]?.label ?? ""; color: Theme.textDim; font.pixelSize: 12 }
        }
        Row {
            visible: (footer.item?.actions?.length ?? 0) > 1
            spacing: 6
            QuickKey { icon: "keyboard_arrow_right"; anchors.verticalCenter: parent.verticalCenter }
            Label { anchors.verticalCenter: parent.verticalCenter; text: "More"; color: Theme.textDim; font.pixelSize: 12 }
        }
        Row {
            spacing: 6
            QuickKey { icon: "keyboard_tab"; anchors.verticalCenter: parent.verticalCenter }
            Label { anchors.verticalCenter: parent.verticalCenter; text: "Filter"; color: Theme.textDim; font.pixelSize: 12 }
        }
    }
    Label {
        visible: footer.showTiming && footer.item !== null && footer.item.source === "files" && footer.tookUs >= 0
        anchors { right: parent.right; rightMargin: 18; verticalCenter: parent.verticalCenter; verticalCenterOffset: 1 }
        text: Match.took(footer.tookUs) + (footer.status ? " · " + footer.status.files.toLocaleString(Qt.locale(), "f", 0) + " files indexed" : "")
        color: Theme.textDim; font.pixelSize: 11; opacity: 0.8
    }
}
