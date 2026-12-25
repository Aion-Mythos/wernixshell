// Night light: warmer colours on every monitor, by hand, between two hours, or from sunset to sunrise (Settings >
// Display). hyprsunset does the work and runs only while it is on; Hyprland puts the normal colours back when it ends.
pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import qs.config
import "../utils/Sun.js" as Sun

Singleton {
    id: root
    readonly property int warmest: 2500      // kelvin: lower is warmer
    readonly property int coolest: 6000      // hyprsunset's own default, nearly normal colours
    readonly property int temperature: Math.round(Math.max(warmest, Math.min(coolest, Settings.nightLight.temperature)))
    property bool available: false           // is hyprsunset installed?
    readonly property var plan: ({ mode: Settings.nightLight.mode, on: Settings.nightLight.on,
                                   from: Settings.nightLight.from, until: Settings.nightLight.until,
                                   latitude: Settings.theme.latitude, longitude: Settings.theme.longitude })
    readonly property bool noPlace: plan.mode === "sunset" && (plan.latitude === null || plan.longitude === null)
    // Switching by hand during a schedule: { on, until }. Not saved, so a restart goes back to the schedule.
    property var override: null
    readonly property bool on: available && Sun.isOn(plan, clock.date, override)
    signal switched()                        // by the user, not by the schedule (for the toast)

    function set(value) {
        if (!available) return;
        if (plan.mode === "manual") Settings.set("nightLight", "on", value);
        else override = { on: value, until: Sun.nextChange(plan, clock.date) };
        switched();
    }
    function toggle() { set(!on); }
    function check() { find.running = true; }

    // A different schedule starts afresh.
    Connections {
        target: Settings.nightLight
        function onModeChanged() { root.override = null; }
        function onFromChanged() { root.override = null; }
        function onUntilChanged() { root.override = null; }
    }
    Connections {
        target: Settings.theme
        function onLatitudeChanged() { root.override = null; }
        function onLongitudeChanged() { root.override = null; }
    }
    SystemClock { id: clock; precision: SystemClock.Minutes }
    Process {
        id: find
        running: true
        command: ["sh", "-c", "command -v hyprsunset"]
        onExited: code => root.available = code === 0
    }

    // ---------- hyprsunset ----------
    // Hyprland lets only one hyprsunset work at a time; a second one quits. So if ours quits (you run your own, or the
    // one from before a shell reload is still closing) we talk to the one that is there, and start ours if none answers.
    // Ours is ended with KILL (9): hyprsunset 0.4 crashes when a message reaches it while it closes after a TERM. Nothing is
    // lost, because Hyprland puts the normal colours back as soon as it is gone.
    onOnChanged: {
        if (on) { daemon.running = true; return; }
        daemon.signal(9);
        daemon.running = false;              // or a second "running = true" from below would start it again
    }

    Process {
        id: daemon
        // setpriv ends it with the shell, so a crashed shell cannot leave the screen warm. A config path with no
        // file keeps the profiles of a hyprsunset.conf out; it is an option itself because hyprsunset 0.4 reads it as one too.
        command: ["setpriv", "--pdeathsig", "KILL", "hyprsunset", "--config", "--verbose", "--temperature", String(root.temperature)]
        onExited: if (root.on) retry.restart()
    }

    // One hyprctl at a time: a slider drag sends the newest warmth whenever the last one is done.
    readonly property string wanted: on ? "temperature " + temperature : "identity"
    property string sent: ""
    property int tries: 0
    onWantedChanged: if (on || sent !== "") apply()       // off at start-up: leave the screen alone
    function apply() { tries = 5; send(); }
    function send() {
        if (hyprctl.running) return;
        sent = wanted;
        hyprctl.command = ["hyprctl", "hyprsunset", ...sent.split(" ")];
        hyprctl.running = true;
    }
    Process {
        id: hyprctl
        onExited: code => {
            if (root.sent !== root.wanted) retry.restart();
            else if (code !== 0 && root.on && root.tries-- > 0) { daemon.running = true; retry.restart(); }   // none there, or not listening yet
        }
    }
    Timer { id: retry; interval: 100; onTriggered: root.send() }
    // While we use someone else's: put our warmth back if its own profile changed it, or start ours once it is gone.
    Timer { interval: 5000; repeat: true; running: root.on && !daemon.running; onTriggered: { root.tries = 1; root.send(); } }

    // qs -c wernixshell ipc call nightlight toggle   (for a keybind)
    IpcHandler { target: "nightlight"; function toggle(): void { root.toggle(); } }
}
