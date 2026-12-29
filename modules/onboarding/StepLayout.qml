// Wizard step 2: which layout. It applies at once, so the desktop behind the wizard shows the choice.
import QtQuick
import qs.components
import qs.config
import qs.modules.settings
import qs.services
import "../../utils/Layout.js" as Layout

Item {
    Segmented {
        id: looks
        options: Layout.list
        current: Settings.shell.layout
        onPicked: v => Settings.set("shell", "layout", v)
    }
    Label {
        anchors { top: looks.bottom; topMargin: 12; left: parent.left; right: parent.right }
        text: Layout.list.find(l => l.value === looks.current)?.note ?? ""
        wrapMode: Text.WordWrap; color: Theme.textDim
    }
}
