// Opens the full-screen dashboard. With Settings > Bar > Processor and memory on, it is two hexagons that fill up as the
// computer gets busier: the processor and the memory.
import QtQuick
import qs.components
import qs.config
import qs.services

BarButton {
    id: button
    readonly property bool stats: Settings.bar.stats
    implicitHeight: Theme.barVertical && stats ? gauges.implicitHeight + 8 : 28
    onClicked: DashboardState.toggle()
    Icon { visible: !button.stats; anchors.verticalCenter: parent.verticalCenter; text: "monitoring"; color: DashboardState.open ? Theme.barMark : Theme.barDim }
    Grid {
        id: gauges
        visible: button.stats
        anchors.verticalCenter: parent.verticalCenter
        columns: Theme.barVertical ? 1 : 2
        spacing: 4
        Repeater {
            model: [{ icon: "memory", value: SystemStats.cpu }, { icon: "developer_board", value: SystemStats.memory }]
            HexGauge {
                id: gauge
                required property var modelData
                size: 24; value: modelData.value
                track: Theme.barTile; colour: value > 0.9 ? Theme.barError : Qt.alpha(Theme.barMark, 0.45)
                Icon { anchors.centerIn: parent; text: gauge.modelData.icon; size: 13; color: gauge.value > 0.9 ? Theme.barOnMark : Theme.barText }
            }
        }
    }
}
