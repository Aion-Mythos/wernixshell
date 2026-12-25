// The processor, the one solid block of the dashboard: how busy it is, a live graph, its speed and load, and every core as a cell
// of a honeycomb.
import QtQuick
import qs.components
import qs.services

CutShape {
    id: block
    topRight: 48; bottomRight: 48
    fill: Theme.accent
    Label { id: name; x: 24; y: 16; text: "Processor"; color: Theme.textOnAccent; font.pixelSize: 18; font.weight: Font.DemiBold }
    Label { anchors { left: name.right; leftMargin: 14; right: cores.left; rightMargin: 24; baseline: name.baseline }
            text: SystemStats.cpuName; textFormat: Text.PlainText; elide: Text.ElideRight; color: Theme.textOnAccent }
    Label { id: figure; x: 24; y: 42; height: 52; text: Math.round(SystemStats.cpu * 100); font.family: Theme.fontTitle; font.pixelSize: 44; color: Theme.textOnAccent }
    Label { id: unit; anchors { left: figure.right; leftMargin: 4; baseline: figure.baseline } text: "%"; font.pixelSize: 15; color: Theme.textOnAccent }
    Label { anchors { left: unit.right; leftMargin: 20; right: cores.left; rightMargin: 24; baseline: figure.baseline }
            elide: Text.ElideRight; color: Theme.textOnAccent
            text: [SystemStats.cpuMhz > 0 && (SystemStats.cpuMhz / 1000).toFixed(1) + " GHz", SystemStats.load && "load " + SystemStats.load.replace(/\s+/g, " ")].filter(x => x).join(", ") }
    LiveGraph { anchors { left: parent.left; leftMargin: 24; right: cores.left; rightMargin: 32; top: figure.bottom; topMargin: 6; bottom: parent.bottom; bottomMargin: 20 }
                ink: Theme.textOnAccent; values: SystemStats.history.cpu ?? []; ceiling: 1 }
    Cores { id: cores; anchors { right: parent.right; rightMargin: 36; top: parent.top; topMargin: 20; bottom: parent.bottom; bottomMargin: 20 } width: parent.width * 0.3 }
}
