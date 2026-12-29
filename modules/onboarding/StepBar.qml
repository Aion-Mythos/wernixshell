// Wizard step 5: bar style, with a small picture of the result.
import QtQuick
import qs.components
import qs.config
import qs.modules.settings
import qs.services
import "../../utils/BarStyles.js" as BarStyles

Item {
    BarPreview { id: pic; anchors.top: parent.top; width: 400; height: 225 }
    Segmented {
        id: looks
        anchors { top: pic.bottom; topMargin: 16 }
        options: BarStyles.list
        current: BarStyles.current(Settings.bar.style)
        onPicked: v => Settings.set("bar", "style", v)
    }
    Label {
        anchors { top: looks.bottom; topMargin: 12; left: parent.left; right: parent.right }
        text: BarStyles.list.find(s => s.value === looks.current)?.note ?? ""
        wrapMode: Text.WordWrap; color: Theme.textDim
    }
}
