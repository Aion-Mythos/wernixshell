// pbd, the battery-aware power daemon: what it sees now, when it saves power or suspends, and its tools. Changes are
// collected and written to /etc/pbd/pbd.toml in one go, so the password is asked once.
import QtQuick
import Quickshell
import Quickshell.Io
import qs.components
import qs.config
import qs.modules.settings
import qs.modules.settings.rows
import qs.services
import "../../../utils/Pbd.js" as P
import "../../../utils/Timers.js" as Format

PageBase {
    id: page
    title: "Battery daemon"

    property bool installed: false
    property var pending: ({})          // "table.key" -> TOML value (null = back to the default)
    readonly property bool changed: Object.keys(pending).length > 0
    property string error: ""

    function value(path, fallback) {
        const [table, key] = path.split(".");
        const v = path in pending ? pending[path] : P.get(conf.text(), table, key);
        return v === undefined || v === null ? fallback : String(v).replace(/"/g, "");
    }
    function pick(path, v) { pending = Object.assign({}, pending, { [path]: v }); }
    function apply() {
        let text = conf.text();
        for (const path in pending) text = P.set(text, path.split(".")[0], path.split(".")[1], pending[path]);
        error = "";
        write.command = ["sh", Quickshell.shellPath("utils/pbd-apply.sh"), text];
        write.running = true;
    }
    function run(args) { error = ""; tool.command = ["pbctl", ...args]; tool.running = true; }
    function refresh() { if (SettingsState.open) { conf.reload(); Pbd.refresh(); } }

    Connections { target: SettingsState; function onOpenChanged() { page.refresh(); } }
    Component.onCompleted: refresh()
    Timer { interval: 5000; repeat: true; running: SettingsState.open && page.visible; onTriggered: Pbd.refresh() }

    FileView { id: conf; path: "/etc/pbd/pbd.toml"; blockLoading: true; printErrors: false
               onLoaded: page.installed = true; onLoadFailed: page.installed = false }
    Process {
        id: write
        stderr: StdioCollector { id: writeError }
        onExited: code => { if (code === 0) { page.pending = ({}); conf.reload(); Pbd.refresh(); } else page.error = writeError.text.trim() || "Not saved."; }
    }
    Process {
        id: tool
        stderr: StdioCollector { id: toolError }
        onExited: code => { if (code !== 0) page.error = toolError.text.trim(); Pbd.refresh(); }
    }

    SectionHeader { text: "Now" }
    RowGroup {
        footer: Pbd.running ? "" : page.installed ? "pbd is not running. Start it with: sudo systemctl enable --now pbd" : "pbd is not installed. It comes as the package “pbd”, built together with the shell."
        InfoRow { settingId: "pbd.status"; label: "pbd"; subtext: Pbd.running ? Pbd.reason : "Battery-aware power profiles"; value: Pbd.running ? "Running" : "Off" }
        InfoRow { visible: Pbd.running; label: "Power mode"; value: Pbd.profile }
        InfoRow { visible: Pbd.timeLeft >= 0; label: "Time left"; subtext: "Down to where this battery really gives out."; value: Format.length(Pbd.timeLeft) }
        InfoRow { visible: Pbd.health >= 0; label: "Battery health"; value: Math.round(Pbd.health * 100) + "%" }
    }

    SectionHeader { text: "While saving power"; description: "When the power mode is Saver on battery. Plugging in puts everything back. This works without pbd too." }
    RowGroup {
        ToggleRow {
            settingPath: "saver.dim"; settingId: "saver.dim"; text: "Dim the screen"; subtext: "Down to 40%."
            checked: Settings.get("saver", "dim")
            onToggled: v => Settings.set("saver", "dim", v)
        }
        ToggleRow {
            settingPath: "saver.refresh"; settingId: "saver.refresh"; text: "Lower the refresh rate"; subtext: "Only on screens that offer a slower one."
            checked: Settings.get("saver", "refresh")
            onToggled: v => Settings.set("saver", "refresh", v)
        }
        ToggleRow {
            settingPath: "saver.keys"; settingId: "saver.keys"; text: "Keyboard light off"; subtext: "Only on keyboards that have one."
            checked: Settings.get("saver", "keys")
            onToggled: v => Settings.set("saver", "keys", v)
        }
    }

    SectionHeader { visible: page.installed; text: "Behaviour" }
    RowGroup {
        visible: page.installed
        SelectRow {
            settingId: "pbd.ac"; label: "Power mode when plugged in"
            options: [{ value: "power-saver", label: "Saver" }, { value: "balanced", label: "Balanced" }, { value: "performance", label: "Performance" }]
            current: page.value("profiles.ac", "balanced")
            onPicked: v => page.pick("profiles.ac", '"' + v + '"')
        }
        SelectRow {
            settingId: "pbd.battery"; label: "Power mode on battery"; subtext: "Saver still takes over when the battery runs low."
            options: [{ value: "power-saver", label: "Saver" }, { value: "balanced", label: "Balanced" }, { value: "performance", label: "Performance" }]
            current: page.value("profiles.battery", "balanced")
            onPicked: v => page.pick("profiles.battery", '"' + v + '"')
        }
        SelectRow {
            settingId: "pbd.lowCharge"; label: "Save power below"
            options: [10, 15, 20, 30, 40].map(n => ({ value: n, label: n + "%" }))
            current: Number(page.value("thresholds.low_charge_pct", 20))
            onPicked: v => page.pick("thresholds.low_charge_pct", v + ".0")
        }
        SelectRow {
            settingId: "pbd.lowTime"; label: "Or with less time left than"
            options: [15, 30, 45, 60].map(n => ({ value: n, label: n + " min" }))
            current: Number(page.value("thresholds.low_time_left_min", 30))
            onPicked: v => page.pick("thresholds.low_time_left_min", v + ".0")
        }
        ToggleRow {
            settingId: "pbd.suspend"; text: "Suspend on a critical battery"; subtext: "When the warning's countdown ends without an answer."
            checked: page.value("suspend.auto_suspend", "true") === "true"
            onToggled: v => page.pick("suspend.auto_suspend", String(v))
        }
        SelectRow {
            settingId: "pbd.countdown"; label: "Countdown before suspending"
            options: [30, 60, 120, 300].map(n => ({ value: n, label: n + " s" }))
            current: Number(page.value("timing.countdown_s", 60))
            onPicked: v => page.pick("timing.countdown_s", v + ".0")
        }
        SelectRow {
            settingId: "pbd.chargeStop"; label: "Stop charging at"; subtext: "Only on laptops whose firmware supports it. “Not set” leaves it alone."
            options: [{ value: 0, label: "Not set" }, ...[60, 70, 80, 90, 100].map(n => ({ value: n, label: n + "%" }))]
            current: Number(page.value("battery.charge_stop_threshold", 0))
            onPicked: v => page.pick("battery.charge_stop_threshold", v === 0 ? null : String(v))
        }
        ActionRow {
            visible: page.changed || page.error !== ""
            label: page.changed ? "Unsaved changes" : "Something went wrong"; subtext: page.error !== "" ? page.error : "Saving asks for your password."
            buttonText: write.running ? "Saving…" : "Save"; accent: true
            onActivated: if (page.changed && !write.running) page.apply()
        }
    }

    SectionHeader { visible: Pbd.running; text: "Tools" }
    RowGroup {
        visible: Pbd.running
        ActionRow { settingId: "pbd.auto"; label: "Automatic power mode"; subtext: "Drop a mode you chose by hand."; buttonText: "Automatic"; onActivated: page.run(["auto"]) }
        ActionRow { settingId: "pbd.test"; label: "Test the warning"; subtext: "Needs pbd-agent. It does not suspend."; buttonText: "Test"; onActivated: page.run(["test-warning", "critical"]) }
        ActionRow { settingId: "pbd.forget"; label: "Forget the learned cutoff"; subtext: "After you replace the battery."; buttonText: "Forget"; destructive: true; onActivated: page.run(["forget-cutoff"]) }
    }
}
