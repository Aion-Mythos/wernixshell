// The frame of every settings page: a big title (with a back arrow on sub-pages) and a scrolling, centred column of
// sections. Put SectionHeader and RowGroup items inside it.
//   PageBase { title: "Sound"; SectionHeader { text: "Output" } RowGroup { ToggleRow { ... } } }
import QtQuick
import qs.components
import qs.services

Item {
    id: page
    property string title
    property bool isSubPage: false
    default property alias content: col.data
    // An optional strip that stays in view while the sections below scroll (the Lock Screen page keeps its live preview there).
    property alias sticky: stickyBox.data
    property real stickyHeight: 0

    Row {
        id: header
        x: col.x                                 // the title lines up with the column, wherever the window is wide
        height: 48
        spacing: 12
        Rectangle {   // back button, only on sub-pages
            visible: page.isSubPage
            width: 42; height: 42; radius: 21
            anchors.verticalCenter: parent.verticalCenter
            color: Theme.surfaceHigh
            Icon { anchors.centerIn: parent; text: "arrow_back"; size: 22 }
            HoverHandler { id: backHover }
            Rectangle { anchors.fill: parent; radius: 21; color: Qt.alpha(Theme.text, backHover.hovered ? 0.1 : 0)
                        Behavior on color { ColorAnimation { duration: Theme.dur(120) } } }
            TapHandler { onTapped: SettingsState.popPage() }
        }
        Label { visible: page.isSubPage; anchors.verticalCenter: parent.verticalCenter; text: (SettingsIndex.pages[SettingsState.page]?.name ?? "") + "  ›"
                color: Theme.textDim; font.pixelSize: 16 }
        Label { anchors.verticalCenter: parent.verticalCenter; text: page.title; font.pixelSize: 26; font.weight: Font.DemiBold }
    }

    Item { id: stickyBox; y: header.height + 10; width: parent.width; height: page.stickyHeight; visible: page.stickyHeight > 0 }

    Flickable {
        id: flick
        y: header.height + 10 + (page.stickyHeight > 0 ? page.stickyHeight + 12 : 0)
        width: parent.width; height: parent.height - y
        contentWidth: width
        contentHeight: col.height + 40
        clip: true
        boundsBehavior: Flickable.StopAtBounds

        Column {
            id: col
            width: Math.min(1000, flick.width - 20)
            x: (flick.width - width) / 2            // centred; the column never gets wider than 1000
            y: 0
            spacing: 4
        }
    }

    // Arrow keys, Page Up/Down, Home and End scroll the page (not while a drop-down menu is open).
    function scrollBy(dy) {
        const max = Math.max(0, flick.contentHeight - flick.height);
        scrollAnim.to = Math.max(0, Math.min(max, flick.contentY + dy));
        scrollAnim.restart();
    }
    NumberAnimation { id: scrollAnim; target: flick; property: "contentY"; duration: Theme.dur(140); easing.type: Easing.OutCubic }
    Shortcut { enabled: page.visible && SettingsState.menu === null && !SettingsState.navHover; sequence: "Down"; onActivated: page.scrollBy(90) }
    Shortcut { enabled: page.visible && SettingsState.menu === null && !SettingsState.navHover; sequence: "Up"; onActivated: page.scrollBy(-90) }
    Shortcut { enabled: page.visible && SettingsState.menu === null && !SettingsState.navHover; sequence: "PgDown"; onActivated: page.scrollBy(flick.height * 0.85) }
    Shortcut { enabled: page.visible && SettingsState.menu === null && !SettingsState.navHover; sequence: "PgUp"; onActivated: page.scrollBy(-flick.height * 0.85) }
    Shortcut { enabled: page.visible && SettingsState.menu === null && !SettingsState.navHover; sequence: "Home"; onActivated: page.scrollBy(-1e6) }
    Shortcut { enabled: page.visible && SettingsState.menu === null && !SettingsState.navHover; sequence: "End"; onActivated: page.scrollBy(1e6) }

    // If you arrived from a search result, scroll to the tile that is flashing.
    function showHighlight() {
        const row = SettingsState.rows[SettingsState.highlight];
        if (!row) return;
        const y = row.mapToItem(col, 0, 0).y;
        flick.contentY = Math.max(0, Math.min(y - 70, flick.contentHeight - flick.height));
    }
    Timer { id: later; interval: 80; onTriggered: page.showHighlight() }   // tiles exist a moment after the page loads
    Component.onCompleted: { later.start(); SettingsState.currentPage = page; }
    Connections { target: SettingsState; function onHighlightChanged() { later.start(); } }

    // A thin scroll indicator, shown only when the content is longer than the window. (It sits outside the Flickable,
    // because things inside a Flickable scroll away with the content.)
    Rectangle {
        visible: flick.contentHeight > flick.height
        x: page.width - 6; width: 4; radius: 2
        y: flick.y + flick.contentY * flick.height / flick.contentHeight
        height: flick.height * flick.height / flick.contentHeight
        color: Qt.alpha(Theme.text, flick.moving ? 0.35 : 0.15)
        Behavior on color { ColorAnimation { duration: Theme.dur(200) } }
    }
}
