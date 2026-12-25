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
    // power-profiles-daemon and pbd both answer this; powerprofilesctl goes away with the former.
    readonly property var ppd: ["org.freedesktop.UPower.PowerProfiles", "/org/freedesktop/UPower/PowerProfiles", "org.freedesktop.UPower.PowerProfiles", "ActiveProfile"]
    // pbd counts down to where the battery really gives out, not to 0%.
    readonly property real remaining: Pbd.timeLeft >= 0 ? Pbd.timeLeft : dev?.timeToEmpty ?? 0
    Component.onCompleted: Pbd.refresh()

    function fmt(seconds) {
        if (!seconds || seconds <= 0) return "";
        const h = Math.floor(seconds / 3600), m = Math.round(seconds % 3600 / 60);
        return (h > 0 ? h + " h " : "") + m + " min";
    }
    Process { id: getProfile; command: ["busctl", "--system", "--json=short", "get-property", ...col.ppd]; running: true; stdout: StdioCollector { onStreamFinished: { try { col.profile = JSON.parse(text).data; } catch (e) { col.profile = ""; } } } }
    // Once the mode changed, ask both again.
    Process { id: setProfile; onExited: { getProfile.running = true; Pbd.refresh(); } }
    // A picked mode stays until Automatic: only pbd has that, so without it the row is not there.
    readonly property bool automatic: Pbd.running && !Pbd.manual

    Label { text: Math.round(col.pct * 100) + "%"; font.family: Theme.fontTitle; font.pixelSize: 64; lineHeight: 0.9
            color: col.low ? Theme.error : Theme.text }
    Label {
        text: col.charging ? "Charging" + (col.fmt(col.dev?.timeToFull) ? ", " + col.fmt(col.dev?.timeToFull) + " to full" : "")
            : col.dev?.state === UPowerDeviceState.FullyCharged ? "Fully charged"
            : "On battery" + (col.fmt(col.remaining) ? ", " + col.fmt(col.remaining) + " left" : "")
    }
    Item { width: 1; height: 14 }
    SolidBar { width: parent.width; value: col.pct; fill: col.low ? Theme.error : Theme.accent }
    Item { width: 1; height: 20 }
    Label { text: "Power mode"; height: 28; font.pixelSize: 15; font.weight: Font.DemiBold }
    PopoutRow {
        visible: Pbd.running
        text: "Automatic"; checked: col.automatic; note: col.automatic ? "pbd chooses" : ""
        onClicked: { setProfile.command = ["pbctl", "auto"]; setProfile.running = true; }
    }
    Repeater {
        model: [{ value: "power-saver", label: "Saver" }, { value: "balanced", label: "Balanced" }, { value: "performance", label: "Performance" }]
        PopoutRow {
            required property var modelData
            text: modelData.label; checked: !col.automatic && col.profile === modelData.value
            note: col.automatic && col.profile === modelData.value ? "now" : ""
            onClicked: { col.profile = modelData.value; setProfile.command = ["busctl", "--system", "set-property", ...col.ppd, "s", modelData.value]; setProfile.running = true; }
        }
    }
    Label { visible: Pbd.reason !== ""; width: parent.width; wrapMode: Text.WordWrap; color: Theme.textDim; font.pixelSize: 12
            text: Pbd.reason + (Pbd.health >= 0 ? ". Health " + Math.round(Pbd.health * 100) + "%" : "") }
    Item { width: 1; height: 8 }
    PopoutRow { icon: "bolt"; text: "Power settings"; onClicked: PopoutState.openSettings("Power") }
}
