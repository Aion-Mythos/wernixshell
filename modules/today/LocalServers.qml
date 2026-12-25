// The servers that run on this computer; a click opens one in the browser.
import QtQuick
import Quickshell
import qs.components
import qs.services

Column {
    Label { height: 30; text: "Local servers"; font.pixelSize: 15; font.weight: Font.DemiBold }
    ListView {
        id: list
        width: parent.width; height: Math.min(4, count) * 36; spacing: 4
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        model: ScriptModel { values: Work.servers; objectProp: "port" }
        delegate: ServerRow { width: list.width }
    }
    Label { visible: list.count === 0; height: 24; text: "None running"; color: Theme.textDim }
}
