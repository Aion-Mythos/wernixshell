// Settings > Bar > Processor and memory: two hexagons that fill up as the computer gets busier. A click opens the dashboard.
import QtQuick
import qs.components
import qs.config
import qs.services

BarButton {
    id: button
    visible: Settings.bar.stats
    implicitHeight: Theme.barVertical ? gauges.implicitHeight + 8 : 28
    onClicked: DashboardState.toggle()
    Grid {
        id: gauges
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
