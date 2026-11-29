// Screen brightness through brightnessctl. `value` is 0..1; `available` is false on machines without a backlight.
// It is re-read every couple of seconds, so a brightness key (or another program) is noticed too.
pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root
    property real value: 1
    property bool available: false
    signal changedByUser()               // emitted when the value changed after the first read (for the OSD)
    property bool first: true

    function set(v) {
        value = Math.max(0.05, Math.min(1, v));            // never fully black: hard to recover from
        write.command = ["brightnessctl", "-c", "backlight", "set", Math.round(value * 100) + "%"];
        write.running = true;
    }

    Process { id: write }
    Process {
        id: read
        command: ["brightnessctl", "-m", "-c", "backlight"]
        stdout: StdioCollector {
            onStreamFinished: {
                const f = text.trim().split(",");
                if (f.length < 5) return;
                const v = parseInt(f[3]) / 100;
                root.available = true;
                if (Math.abs(v - root.value) > 0.005) {
                    root.value = v;
                    if (!root.first) root.changedByUser();
                }
                root.first = false;
            }
        }
    }
    Timer { interval: 1500; running: true; repeat: true; triggeredOnStart: true; onTriggered: read.running = true }
}
