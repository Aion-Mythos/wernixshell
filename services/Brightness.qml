// Screen brightness through brightnessctl. `value` is 0..1; `available` is false on machines without a backlight.
// The kernel says when the brightness changes, so a brightness key (or another program) is noticed at once and nothing
// runs in between.
pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root
    property real value: 1
    property bool available: false
    signal changedByUser()               // emitted when the value changed after the first read (for the OSD)
    property string device: ""           // the backlight's folder in /sys, once brightnessctl has told us its name
    property real max: 1                 // the device's own number for 100%
    property int sent: 0                 // the percentage last given to brightnessctl

    function set(v) {
        value = Math.max(0.05, Math.min(1, v));            // never fully black: hard to recover from
        if (!write.running) send();                        // while one is running, the newest value goes out when it ends
    }
    function send() {
        sent = Math.round(value * 100);
        write.command = ["brightnessctl", "-c", "backlight", "set", sent + "%"];
        write.running = true;
    }

    Process {
        id: write
        onExited: if (Math.round(root.value * 100) !== root.sent) root.send(); else level.reload()
    }
    Process {
        running: true                    // once: which backlight brightnessctl uses, and where it stands
        command: ["brightnessctl", "-m", "-c", "backlight"]
        stdout: StdioCollector {
            onStreamFinished: {
                const f = text.trim().split(",");          // device,class,current,percent,max
                if (f.length < 5) return;
                root.value = parseInt(f[3]) / 100;
                root.max = parseInt(f[4]);
                root.available = true;
                root.device = "/sys/class/backlight/" + f[0];
            }
        }
    }
    FileView {
        id: level
        path: root.device ? root.device + "/brightness" : ""
        onLoaded: {
            if (write.running) return;                     // our own change is on its way: do not jump back to an older value
            const v = Math.round(parseInt(text()) / root.max * 100) / 100;
            if (Math.abs(v - root.value) > 0.005) { root.value = v; root.changedByUser(); }
        }
    }
    // Only watched, never read: the kernel announces every change on this file, also one made by the keyboard's firmware,
    // which "brightness" stays silent about. The value comes from "brightness" because some drivers scale this one.
    FileView {
        path: root.device ? root.device + "/actual_brightness" : ""
        preload: false
        watchChanges: true
        onFileChanged: level.reload()
    }
}
