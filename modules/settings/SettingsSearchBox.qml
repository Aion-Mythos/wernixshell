// The search box at the top of the sidebar. The text lives in SettingsState.query so the window can show results.
import QtQuick
import qs.components
import qs.services

Rectangle {
    id: box
    signal accepted()
    function focusInput() { input.forceActiveFocus(); input.selectAll(); }

    height: 46
    radius: 23
    color: Theme.surfaceLowest
    border { width: Math.max(1, Theme.borderWidth); color: input.activeFocus ? Theme.accent : Theme.outline }
    Behavior on border.color { ColorAnimation { duration: Theme.dur(150) } }

    // Keep the field in step if the query is cleared from elsewhere (picking a result, Esc).
    Connections {
        target: SettingsState
        function onQueryChanged() { if (input.text !== SettingsState.query) input.text = SettingsState.query; }
    }

    Icon { id: glass; x: 16; anchors.verticalCenter: parent.verticalCenter; text: "search"; size: 22; color: Theme.textDim }
    TextInput {
        id: input
        anchors { left: glass.right; leftMargin: 10; right: clear.left; rightMargin: 6; verticalCenter: parent.verticalCenter }
        color: Theme.text; font.family: Theme.font; font.pixelSize: 15
        selectionColor: Theme.accent
        clip: true
        onTextEdited: SettingsState.query = text
        onAccepted: box.accepted()
        Text { visible: !input.text; text: "Search settings"; color: Theme.textDim; font: input.font }
    }
    Icon {
        id: clear
        anchors { right: parent.right; rightMargin: 14; verticalCenter: parent.verticalCenter }
        visible: SettingsState.query !== ""
        text: "close"; size: 18; color: Theme.textDim
        MouseArea { anchors { fill: parent; margins: -8 } onClicked: SettingsState.query = "" }
    }
}
