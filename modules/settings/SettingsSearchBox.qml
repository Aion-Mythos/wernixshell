// The search field at the top of the sidebar, like macOS. The text lives in SettingsState.query so the window can show results.
import QtQuick
import qs.components
import qs.services

Rectangle {
    id: box
    signal accepted()
    function focusInput() { input.forceActiveFocus(); input.selectAll(); }

    height: 36
    radius: Theme.radius(10)
    color: Qt.alpha(Theme.text, 0.07)
    border { width: input.activeFocus ? 2 : 0; color: Theme.accent }

    // Keep the field in step if the query is cleared from elsewhere (picking a result, Esc).
    Connections {
        target: SettingsState
        function onQueryChanged() { if (input.text !== SettingsState.query) input.text = SettingsState.query; }
    }

    Icon { id: glass; x: 10; anchors.verticalCenter: parent.verticalCenter; text: "search"; size: 20; color: Theme.textDim }
    TextInput {
        id: input
        anchors { left: glass.right; leftMargin: 8; right: clear.left; rightMargin: 6; verticalCenter: parent.verticalCenter }
        color: Theme.text; font.family: Theme.font; font.pixelSize: 14
        selectionColor: Theme.accent; selectedTextColor: Theme.textOnAccent
        clip: true
        activeFocusOnTab: true
        onTextEdited: SettingsState.query = text
        onAccepted: box.accepted()
        Text { visible: !input.text; text: "Search"; color: Theme.textDim; font: input.font }
    }
    Icon {
        id: clear
        anchors { right: parent.right; rightMargin: 10; verticalCenter: parent.verticalCenter }
        visible: SettingsState.query !== ""
        text: "close"; size: 18; color: Theme.textDim
        MouseArea { anchors { fill: parent; margins: -8 } onClicked: SettingsState.query = "" }
    }
}
