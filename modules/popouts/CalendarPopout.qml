// Calendar popout: a month grid with today marked, and arrows to look at other months.
import QtQuick
import Quickshell
import qs.components
import qs.services

Column {
    id: col
    spacing: 8
    width: 280
    property date shown: new Date()                       // the month being looked at
    readonly property date today: clock.date
    SystemClock { id: clock; precision: SystemClock.Minutes }
    Connections { target: PopoutState; function onCurrentChanged() { if (PopoutState.current === "clock") col.shown = new Date(); } }      // opens on this month
    readonly property int first: (new Date(shown.getFullYear(), shown.getMonth(), 1).getDay() + 6) % 7   // Monday = 0
    readonly property int days: new Date(shown.getFullYear(), shown.getMonth() + 1, 0).getDate()
    function move(n) { shown = new Date(shown.getFullYear(), shown.getMonth() + n, 1); }

    Row {
        width: parent.width
        Icon { text: "chevron_left"; anchors.verticalCenter: parent.verticalCenter; TapHandler { onTapped: col.move(-1) } }
        Label { text: Qt.formatDate(col.shown, "MMMM yyyy"); width: parent.width - 56; horizontalAlignment: Text.AlignHCenter
                font.pixelSize: 22; anchors.verticalCenter: parent.verticalCenter
                TapHandler { onTapped: col.shown = new Date() } }      // click the title to jump back to this month
        Icon { text: "chevron_right"; anchors.verticalCenter: parent.verticalCenter; TapHandler { onTapped: col.move(1) } }
    }
    Grid {
        columns: 7
        width: parent.width
        readonly property real cell: width / 7
        Repeater { model: ["Mo", "Tu", "We", "Th", "Fr", "Sa", "Su"]
            Label { required property string modelData; width: parent.cell; height: 24; text: modelData; color: Theme.textDim; font.pixelSize: 11; horizontalAlignment: Text.AlignHCenter } }
        Repeater {
            model: 42
            Item {
                required property int index
                readonly property int day: index - col.first + 1
                readonly property bool inMonth: day >= 1 && day <= col.days
                readonly property bool isToday: inMonth && day === col.today.getDate() && col.shown.getMonth() === col.today.getMonth() && col.shown.getFullYear() === col.today.getFullYear()
                width: parent.cell; height: 34
                Rectangle { anchors.centerIn: parent; width: 30; height: 30; radius: 15; color: Theme.accent; visible: parent.isToday }
                Label { anchors.centerIn: parent; text: parent.inMonth ? parent.day : ""; font.weight: Font.Normal; font.pixelSize: 15
                        color: parent.isToday ? Theme.textOnAccent : Theme.text }
            }
        }
    }
}
