// Shows the current page, or the sub-page on top of it, and animates between them: going deeper slides the new page
// in from the right, going back slides it in from the left, switching pages fades and slides up.
import QtQuick
import qs.services

Item {
    id: host
    // "pages/Audio.qml", or the last sub-page if one is open.
    readonly property string wanted: SettingsState.subPages.length ? SettingsState.subPages[SettingsState.subPages.length - 1]
                                                                    : "pages/" + SettingsIndex.pages[SettingsState.page].file + ".qml"
    readonly property int depth: SettingsState.subPages.length
    property int shownDepth: 0
    property string shown: ""

    onWantedChanged: {
        if (shown === "") { shown = wanted; shownDepth = depth; loader.source = wanted; return; }   // first page: no animation
        swap.restart();
    }

    SequentialAnimation {
        id: swap
        NumberAnimation { target: loader; property: "opacity"; to: 0; duration: Theme.dur(90) }
        ScriptAction {
            script: {
                const dir = host.depth - host.shownDepth;          // +1 deeper, -1 back, 0 a different page
                host.shownDepth = host.depth;
                host.shown = host.wanted;
                loader.source = host.wanted;
                loader.x = dir > 0 ? 48 : dir < 0 ? -48 : 0;
                loader.y = dir === 0 ? 12 : 0;
            }
        }
        ParallelAnimation {
            NumberAnimation { target: loader; property: "opacity"; to: 1; duration: Theme.dur(200) }
            NumberAnimation { target: loader; property: "x"; to: 0; duration: Theme.dur(240); easing.type: Easing.OutCubic }
            NumberAnimation { target: loader; property: "y"; to: 0; duration: Theme.dur(240); easing.type: Easing.OutCubic }
        }
    }

    Loader {
        id: loader
        width: parent.width
        height: parent.height
        onLoaded: if (item && item.isSubPage !== undefined) item.isSubPage = host.depth > 0     // sub-pages get a back arrow
    }
}
