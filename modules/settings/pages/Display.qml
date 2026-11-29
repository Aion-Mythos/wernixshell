// Display: screen brightness (brightnessctl) and a read-only list of monitors.
import QtQuick
import Quickshell.Hyprland
import Quickshell.Io
import qs.components
import qs.modules.settings
import qs.modules.settings.rows
import qs.services

PageBase {
    id: page
    title: "Display"

    property real brightness: 1            // 0..1
    property bool hasBacklight: true

    // `brightnessctl -m` prints one machine-readable line: name,class,value,percent,max
    Process {
        id: read
        command: ["brightnessctl", "-m", "-c", "backlight"]   // only real screen backlights, not keyboard LEDs
        running: true
        stdout: StdioCollector {
            onStreamFinished: {
                const f = text.trim().split(",");
                if (f.length >= 5) page.brightness = parseInt(f[3]) / 100;
                else page.hasBacklight = false;
            }
        }
        onExited: code => { if (code !== 0) page.hasBacklight = false; }   // no backlight device (desktops, VMs)
    }
    Process { id: write }                   // runs `brightnessctl set N%`
    function setBrightness(v) {
        brightness = Math.max(0.05, v);     // never below 5%: a black screen is hard to recover from
        write.command = ["brightnessctl", "-c", "backlight", "set", Math.round(brightness * 100) + "%"];
        write.running = true;
    }

    SectionHeader { text: "Brightness" }
    RowGroup {
        SliderRow {
            settingId: "disp.brightness"
            visible: page.hasBacklight
            icon: "brightness_6"; label: "Screen brightness"
            value: page.brightness
            valueLabel: Math.round(page.brightness * 100) + "%"
            onMoved: v => page.setBrightness(v)
        }
        InfoRow { visible: !page.hasBacklight; label: "Screen brightness"; subtext: "No adjustable backlight found." }
    }

    SectionHeader { text: "Monitors" }
    RowGroup {
        Repeater {
            model: Hyprland.monitors.values
            InfoRow {
                required property var modelData
                required property int index
                settingId: index === 0 ? "disp.monitors" : ""
                label: modelData.name + (modelData.focused ? "  (focused)" : "")
                subtext: modelData.width + " × " + modelData.height + " @ " + Math.round(modelData.lastIpcObject.refreshRate ?? 0) + " Hz  ·  scale " + modelData.scale
            }
        }
        InfoRow { label: "Resolution and scale"; subtext: "These are set in your Hyprland config." }
    }
}
