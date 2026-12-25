// The search field at the top of the rail. The text lives in SettingsState.query so the window can show results.
import QtQuick
import qs.components
import qs.services

Rectangle {
    id: box
    signal accepted()
    function focusInput() { input.forceActiveFocus(); input.selectAll(); }

    height: 38
    color: Qt.alpha(Theme.textOnAccent, 0.14)
    Rectangle { visible: input.activeFocus; anchors { left: parent.left; right: parent.right; bottom: parent.bottom } height: 3; color: Theme.textOnAccent }

    // Keep the field in step if the query is cleared from elsewhere (picking a result, Esc).
    Connections {
        target: SettingsState
        function onQueryChanged() { if (input.text !== SettingsState.query) input.text = SettingsState.query; }
    }

    Icon { id: glass; x: 10; anchors.verticalCenter: parent.verticalCenter; text: "search"; size: 20; color: Theme.textOnAccent }
    TextInput {
        id: input
        anchors { left: glass.right; leftMargin: 8; right: clear.left; rightMargin: 6; verticalCenter: parent.verticalCenter }
        color: Theme.textOnAccent; font.family: Theme.font; font.pixelSize: 13
        selectionColor: Theme.textOnAccent; selectedTextColor: Theme.accent
        clip: true
        activeFocusOnTab: true
        onTextEdited: SettingsState.query = text
        onAccepted: box.accepted()
        Label { visible: !input.text; text: "Search"; color: Theme.textOnAccent }
    }
    Icon {
        id: clear
        anchors { right: parent.right; rightMargin: 10; verticalCenter: parent.verticalCenter }
        visible: SettingsState.query !== ""
        text: "close"; size: 18; color: Theme.textOnAccent
        MouseArea { anchors { fill: parent; margins: -8 } onClicked: SettingsState.query = "" }
    }
}
