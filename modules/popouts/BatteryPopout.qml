// Battery popout: charge, state, time left and the power profile.
import QtQuick
import Quickshell.Io
import Quickshell.Services.UPower
import qs.components
import qs.services

Column {
    id: col
    spacing: 0
    width: 260
    readonly property var dev: UPower.displayDevice
    readonly property real pct: dev?.percentage ?? 0
    readonly property bool charging: dev?.state === UPowerDeviceState.Charging
    readonly property bool low: pct < 0.15 && !charging
    property string profile: ""

    function fmt(seconds) {
        if (!seconds || seconds <= 0) return "";
        const h = Math.floor(seconds / 3600), m = Math.round(seconds % 3600 / 60);
        return (h > 0 ? h + " h " : "") + m + " min";
    }
    Process { id: getProfile; command: ["powerprofilesctl", "get"]; running: true; stdout: StdioCollector { onStreamFinished: col.profile = text.trim() } }
    Process { id: setProfile }

    Label { text: Math.round(col.pct * 100) + "%"; font.family: Theme.fontTitle; font.pixelSize: 64; lineHeight: 0.9
            color: col.low ? Theme.error : Theme.text }
    Label {
        text: col.charging ? "Charging" + (col.fmt(col.dev?.timeToFull) ? ", " + col.fmt(col.dev?.timeToFull) + " to full" : "")
            : col.dev?.state === UPowerDeviceState.FullyCharged ? "Fully charged"
            : "On battery" + (col.fmt(col.dev?.timeToEmpty) ? ", " + col.fmt(col.dev?.timeToEmpty) + " left" : "")
    }
    Item { width: 1; height: 14 }
    SolidBar { width: parent.width; value: col.pct; fill: col.low ? Theme.error : Theme.accent }
    Item { width: 1; height: 20 }
    Label { text: "Power mode"; height: 28; font.pixelSize: 15; font.weight: Font.DemiBold }
    Repeater {
        model: [{ value: "power-saver", label: "Saver" }, { value: "balanced", label: "Balanced" }, { value: "performance", label: "Performance" }]
        PopoutRow {
            required property var modelData
            text: modelData.label; checked: col.profile === modelData.value
            onClicked: { col.profile = modelData.value; setProfile.command = ["powerprofilesctl", "set", modelData.value]; setProfile.running = true; }
        }
    }
    Item { width: 1; height: 8 }
    PopoutRow { icon: "bolt"; text: "Power settings"; onClicked: PopoutState.openSettings("Power") }
}
