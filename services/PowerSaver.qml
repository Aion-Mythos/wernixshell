pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Services.UPower
import qs.config
import "../utils/Monitors.js" as Monitors

// While the power mode is Saver and the laptop is on battery: a dimmer screen, a slower refresh rate and no keyboard
// light. All of it goes back when either ends, except what you changed yourself in the meantime. (Video wallpapers
// pause on battery already, see Wallpapers.) pbd and power-profiles-daemon both report the mode.
// shortcut: what was there before is only remembered while the shell runs; restarting it while saving keeps the dim.
Singleton {
    id: root
    readonly property bool active: UPower.onBattery === true && PowerProfiles.profile === PowerProfile.PowerSaver
    readonly property real level: 0.4

    property real before: -1          // the brightness we took down, -1 when we did not
    property var slowed: ({})         // monitor name -> { from, to }
    property bool keysOff: false

    readonly property bool dim: active && Settings.ready && Settings.get("saver", "dim") && Brightness.available
    readonly property bool slow: active && Settings.ready && Settings.get("saver", "refresh")
    readonly property bool dark: active && Settings.ready && Settings.get("saver", "keys")

    onDimChanged: {
        if (dim && Brightness.value > level) { before = Brightness.value; Brightness.set(level); }
        else if (!dim && before >= 0) {
            if (Math.abs(Brightness.value - level) < 0.02) Brightness.set(before);
            before = -1;
        }
    }

    onSlowChanged: slow ? slowDown() : speedUp()
    Connections { target: Displays; function onMonitorsChanged() { if (root.slow) root.slowDown(); } }
    function slowDown() {
        for (const m of Displays.monitors) {
            const to = Monitors.saverMode(m);
            if (to === "" || slowed[m.name]) continue;
            slowed[m.name] = { from: Monitors.currentMode(m), to: to };
            Displays.apply(m.name, to, m.scale);
        }
    }
    function speedUp() {
        for (const m of Displays.monitors) {
            const s = slowed[m.name];
            if (s && Monitors.currentMode(m) === s.to) Displays.apply(m.name, s.from, m.scale);
        }
        slowed = ({});
    }

    // brightnessctl keeps the old level itself (-s, -r). Without a keyboard light both commands just fail.
    onDarkChanged: {
        if (dark) Quickshell.execDetached(["sh", "-c", '[ "$(brightnessctl -d "*kbd_backlight" get)" -gt 0 ] && brightnessctl -d "*kbd_backlight" -s set 0']);
        else if (keysOff) Quickshell.execDetached(["brightnessctl", "-d", "*kbd_backlight", "-r"]);
        keysOff = dark;
    }
}
