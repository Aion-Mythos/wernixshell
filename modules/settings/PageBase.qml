// The frame of every settings page: the title (with a back button on sub-pages), an optional strip that stays
// in view, and a scrolling, centred column of sections (never wider than 740 px). Put SectionHeader and RowGroup items inside it.
//   PageBase { title: "Sound"; SectionHeader { text: "Output" } RowGroup { ToggleRow { ... } } }
import QtQuick
import qs.components
import qs.services

Item {
    id: page
    property string title
    property bool isSubPage: false
    default property alias content: col.data
    // An optional strip that stays in view while the sections below scroll (the Lock Screen pages keep their live preview there).
    property alias sticky: stickyBox.data
    property real stickyHeight: 0
    property alias headerActions: header.actions        // small controls at the right end of the header
    readonly property real columnWidth: Math.min(740, width - 64)
    readonly property real columnX: (width - columnWidth) / 2

    PageHeader {
        id: header
        z: 5                                              // above the scrolling column, so a tooltip from the header can overlap it
        x: page.columnX; width: page.columnWidth
        title: page.title
        crumb: page.isSubPage ? (SettingsIndex.pages[SettingsState.page]?.name ?? "") : ""
        onBack: SettingsState.popPage()
    }
    Rectangle {      // a hairline under the header once content scrolls beneath it
        y: flick.y - 1; width: parent.width; height: 1; color: Theme.outline
        opacity: flick.contentY > 2 ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: Theme.dur(120); easing.type: Theme.ease } }
    }

    Item { id: stickyBox; x: page.columnX; y: header.height; width: page.columnWidth; height: page.stickyHeight; visible: page.stickyHeight > 0 }

    Flickable {
        id: flick
        y: header.height + (page.stickyHeight > 0 ? page.stickyHeight + 12 : 0)
        width: parent.width; height: parent.height - y
        contentWidth: width
        contentHeight: col.height + 48
        clip: true
        boundsBehavior: Flickable.StopAtBounds

        Column {
            id: col
            width: page.columnWidth
            x: page.columnX
            y: 0
            spacing: 8
        }
    }

    // Arrow keys, Page Up/Down, Home and End scroll the page (not while a drop-down menu is open).
    function scrollBy(dy) {
        const max = Math.max(0, flick.contentHeight - flick.height);
        scrollAnim.to = Math.max(0, Math.min(max, flick.contentY + dy));
        scrollAnim.restart();
    }
    // Just far enough to show all of `item`, which may have grown this moment (so the content's height is not asked).
    function reveal(item) {
        const y = item.mapToItem(col, 0, 0).y, to = Math.min(y, Math.max(flick.contentY, y + item.height + 12 - flick.height));
        if (to !== flick.contentY) { scrollAnim.to = to; scrollAnim.restart(); }
    }
    NumberAnimation { id: scrollAnim; target: flick; property: "contentY"; duration: Theme.dur(140); easing.type: Theme.ease }
    Shortcut { enabled: page.visible && SettingsState.menu === null && !SettingsState.navHover; sequence: "Down"; onActivated: page.scrollBy(90) }
    Shortcut { enabled: page.visible && SettingsState.menu === null && !SettingsState.navHover; sequence: "Up"; onActivated: page.scrollBy(-90) }
    Shortcut { enabled: page.visible && SettingsState.menu === null && !SettingsState.navHover; sequence: "PgDown"; onActivated: page.scrollBy(flick.height * 0.85) }
    Shortcut { enabled: page.visible && SettingsState.menu === null && !SettingsState.navHover; sequence: "PgUp"; onActivated: page.scrollBy(-flick.height * 0.85) }
    Shortcut { enabled: page.visible && SettingsState.menu === null && !SettingsState.navHover; sequence: "Home"; onActivated: page.scrollBy(-1e6) }
    Shortcut { enabled: page.visible && SettingsState.menu === null && !SettingsState.navHover; sequence: "End"; onActivated: page.scrollBy(1e6) }

    // If you arrived from a search result, scroll to the row that is flashing.
    function showHighlight() {
        const row = SettingsState.rows[SettingsState.highlight];
        if (!row) return;
        const y = row.mapToItem(col, 0, 0).y;
        flick.contentY = Math.max(0, Math.min(y - 70, flick.contentHeight - flick.height));
    }
    Timer { id: later; interval: 80; onTriggered: page.showHighlight() }   // rows exist a moment after the page loads
    Component.onCompleted: { later.start(); SettingsState.currentPage = page; }
    Connections { target: SettingsState; function onHighlightChanged() { later.start(); } }

    // A thin scroll indicator, shown only when the content is longer than the window. (It sits outside the Flickable,
    // because things inside a Flickable scroll away with the content.)
    Rectangle {
        visible: flick.contentHeight > flick.height
        x: page.width - 8; width: 4
        y: flick.y + flick.contentY * flick.height / flick.contentHeight
        height: flick.height * flick.height / flick.contentHeight
        color: Qt.alpha(Theme.text, flick.moving ? 0.35 : 0.15)
        Behavior on color { ColorAnimation { duration: Theme.dur(200); easing.type: Theme.ease } }
    }
}
