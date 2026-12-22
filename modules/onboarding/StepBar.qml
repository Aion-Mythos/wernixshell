// Wizard step 5: bar position and style, with a small picture of the result.
import QtQuick
import qs.components
import qs.config
import qs.modules.settings
import qs.services
import "../../utils/BarStyles.js" as BarStyles

Item {
    BarPreview { id: pic; anchors { top: parent.top; horizontalCenter: parent.horizontalCenter } width: 400; height: 225 }
    Segmented {
        id: where
        anchors { top: pic.bottom; topMargin: 14; horizontalCenter: parent.horizontalCenter }
        options: [{ value: "top", label: "Top" }, { value: "bottom", label: "Bottom" }, { value: "left", label: "Left" }, { value: "right", label: "Right" }]
        current: Settings.bar.position
        onPicked: v => Settings.set("bar", "position", v)
    }
    Segmented {
        anchors { top: where.bottom; topMargin: 14; horizontalCenter: parent.horizontalCenter }
        options: BarStyles.list
        current: Settings.bar.style
        onPicked: v => Settings.set("bar", "style", v)
    }
}
