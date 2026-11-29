// Battery popout: charge, state, time left and the power profile.
import QtQuick
import Quickshell.Io
import Quickshell.Services.UPower
import qs.components
import qs.services

Column {
    id: col
    spacing: 10
    width: 280
    readonly property var dev: UPower.displayDevice
    readonly property real pct: dev?.percentage ?? 0
    readonly property bool charging: dev?.state === UPowerDeviceState.Charging
    property string profile: ""

    function fmt(seconds) {
        if (!seconds || seconds <= 0) return "";
        const h = Math.floor(seconds / 3600), m = Math.round(seconds % 3600 / 60);
        return (h > 0 ? h + " h " : "") + m + " min";
    }
    Process { id: getProfile; command: ["powerprofilesctl", "get"]; running: true; stdout: StdioCollector { onStreamFinished: col.profile = text.trim() } }
    Process { id: setProfile }

    Row {
        width: parent.width
        Label { text: "Battery"; font.pixelSize: 15; font.weight: Font.Medium; width: parent.width - pct.width }
        Label { id: pct; text: Math.round(col.pct * 100) + "%"; color: Theme.textDim }
    }
    Rectangle {      // charge bar
        width: parent.width; height: 8; radius: 4; color: Theme.surfaceHigh
        Rectangle { width: parent.width * col.pct; height: parent.height; radius: 4
                    color: col.pct < 0.15 && !col.charging ? Theme.error : Theme.accent }
    }
    Label {
        color: Theme.textDim; font.pixelSize: 12
        text: col.charging ? "Charging" + (col.fmt(col.dev?.timeToFull) ? ", " + col.fmt(col.dev?.timeToFull) + " to full" : "")
            : col.dev?.state === UPowerDeviceState.FullyCharged ? "Fully charged"
            : "On battery" + (col.fmt(col.dev?.timeToEmpty) ? ", " + col.fmt(col.dev?.timeToEmpty) + " left" : "")
    }
    Label { text: "Power mode"; color: Theme.textDim; font.pixelSize: 12 }
    Segmented {
        options: [{ value: "power-saver", label: "Saver" }, { value: "balanced", label: "Balanced" }, { value: "performance", label: "Performance" }]
        current: col.profile
        onPicked: v => { col.profile = v; setProfile.command = ["powerprofilesctl", "set", v]; setProfile.running = true; }
    }
    PopoutRow { icon: "bolt"; text: "Power settings"; onClicked: PopoutState.openSettings("Power") }
}
