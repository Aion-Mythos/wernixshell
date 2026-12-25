// What plays when: listens to the devices, the windows and the shell, and asks services/Sounds.qml for the sound.
import QtQuick
import Quickshell
import Quickshell.Bluetooth
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Networking
import Quickshell.Services.Pipewire
import Quickshell.Services.UPower
import qs.services
import "../../utils/Udev.js" as Udev

Scope {
    id: events
    property bool armed: false                      // everything reports itself once at the start: that is not news
    Timer { interval: 4000; running: true; onTriggered: events.armed = true }
    // Hello, once: not again each time a changed file reloads the shell.
    PersistentProperties { id: greeted; reloadableId: "sounds-greeted"; property bool done: false; onLoaded: if (!done) { done = true; Sounds.play("welcome"); } }
    function play(name) { if (armed) Sounds.play(name); }
    function flip(on) { play(on ? "on" : "off"); }

    // ---- devices
    Process {
        running: true
        command: ["setpriv", "--pdeathsig", "TERM", "udevadm", "monitor", "--udev", "--property", "--subsystem-match=block", "--subsystem-match=usb/usb_device"]
        stdout: SplitParser {
            property string text: ""                // the lines of one event; an empty line ends it
            onRead: line => { if (line !== "") { text += line + "\n"; return; } const e = Udev.event(text); text = ""; if (e) events.device(e); }
        }
    }
    function device(e) {
        const own = e.sound === "eject" && Drives.leaving !== "";        // you ejected it: that already had its message
        if (own) Drives.leaving = "";
        else {
            play(e.sound);
            if (e.drive && e.sound === "eject") Toasts.show("eject", (e.name || "Drive") + " removed", "");
        }
        if (!e.drive) return;
        if (e.sound === "insert") Drives.plugged(); else Drives.refresh();       // the button in the bar then shows what is on it
    }
    Connections {
        target: UPower
        function onOnBatteryChanged() { events.play(UPower.onBattery ? "uncharge" : "charge"); }
    }
    Instantiator {
        model: Bluetooth.devices
        Connections {
            required property var modelData
            target: modelData
            function onConnectedChanged() { events.play(modelData.connected ? "connect" : "disconnect"); }
        }
    }
    Connections { target: Quickshell; function onScreensChanged() { events.play("screen"); } }

    // ---- windows
    Connections {
        target: Hyprland
        function onRawEvent(event) {
            if (event.name === "openwindow") events.play("open");
            else if (event.name === "closewindow") events.play("close");
            else if (event.name === "workspacev2" || event.name === "activespecialv2") events.play("workspace");
            else if (event.name === "fullscreen" && event.data === "1") events.play("fullscreen");
        }
    }

    // ---- the shell
    Connections { target: Drawer; function onOpening() { events.play("drawer"); } function onClosing() { events.play("drawerShut"); } }
    Connections { target: GameMode; function onOnChanged() { events.flip(GameMode.on); } }
    Connections { target: KeepAwake; function onOnChanged() { events.flip(KeepAwake.on); } }
    Connections { target: LidAwake; function onOnChanged() { events.flip(LidAwake.on); } }
    Connections { target: NightLight; function onSwitched() { events.flip(NightLight.on); } }
    Connections { target: Notifs; function onDndChanged() { events.flip(!Notifs.dnd); } }
    Connections { target: Networking; function onWifiEnabledChanged() { events.flip(Networking.wifiEnabled); } }
    Connections { target: Capture; function onRecordingChanged() { events.play(Capture.recording ? "record" : "recorded"); } }
    PwObjectTracker { objects: [Pipewire.defaultAudioSink] }
    Connections { target: Pipewire.defaultAudioSink?.audio ?? null; function onVolumeChanged() { events.play("tick"); } }
}
