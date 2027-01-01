// Phone: pair your phone through KDE Connect, send it files, and what of it shows in the bar. Opening this page starts
// KDE Connect's daemon if it is installed. It then runs until you log out, also when no phone is paired.
import QtQuick
import Quickshell
import Quickshell.Io
import qs.components
import qs.config
import qs.modules.settings
import qs.modules.settings.rows
import qs.services
import "../../../utils/Phone.js" as Logic

PageBase {
    id: page
    title: "Phone"

    readonly property var devices: Phone.state.devices
    readonly property var asking: devices.filter(d => d.pairing === "asked")
    readonly property var paired: devices.filter(d => d.paired && d.pairing !== "asked").sort((a, b) => b.reachable - a.reachable || a.name.localeCompare(b.name))
    readonly property var near: devices.filter(d => !d.paired && d.pairing !== "asked").sort((a, b) => a.name.localeCompare(b.name))
    readonly property bool running: Phone.state.running
    readonly property bool missing: Phone.asked && !Phone.state.installed

    Binding { target: Phone; property: "looking"; value: SettingsState.open }
    Component.onDestruction: Phone.looking = false

    StatusPage {
        visible: page.missing
        icon: "smartphone"; title: "KDE Connect is not installed"
        description: "It links your phone to this computer. Install the package kdeconnect here, and sshfs to see the phone's files, then the KDE Connect app on the phone."
    }
    StatusPage {
        visible: !page.missing && !page.running
        icon: "smartphone"; title: Phone.asked && !Phone.searching ? "KDE Connect does not run" : "Starting KDE Connect…"
        description: Phone.asked && !Phone.searching ? "It did not start, or it stopped." : ""
    }
    RowGroup {
        visible: Phone.asked && !page.running
        ActionRow { label: page.missing ? "Installed it?" : "Try it again"; buttonText: page.missing ? "Check again" : "Start"; accent: true; onActivated: Phone.refresh(true) }
    }

    SectionHeader { visible: page.asking.length > 0; text: "Wants to pair" }
    RowGroup {
        visible: page.asking.length > 0
        Repeater { model: page.asking; PhoneRow { required property var modelData; device: modelData } }
    }

    SectionHeader { visible: page.paired.length > 0; text: "Your devices" }
    RowGroup {
        visible: page.paired.length > 0
        Repeater { model: page.paired; PhoneRow { required property var modelData; required property int index; device: modelData; settingId: index === 0 ? "phone.devices" : "" } }
    }

    SectionHeader { visible: page.running && Phone.phones.length > 0; text: "Files" }
    RowGroup {
        visible: page.running && Phone.phones.length > 0
        SelectRow {
            visible: Phone.phones.length > 1
            label: "Phone"
            options: Phone.phones.map(p => ({ value: p.id, label: p.name }))
            current: Phone.current?.id ?? ""
            onPicked: v => Phone.picked = v
        }
        PhoneFiles { visible: Phone.current?.can.send ?? false }
        ActionRow {
            settingId: "phone.folder"
            label: "Files from the phone"; subtext: "They arrive in " + folder.shown
            buttonText: "Open"
            onActivated: Quickshell.execDetached(["xdg-open", folder.path])
        }
    }
    Process {
        id: folder
        readonly property string device: Phone.current?.id ?? ""
        property string path: Paths.home + "/Downloads"
        readonly property string shown: Logic.clean(path.startsWith(Paths.home + "/") ? "~" + path.slice(Paths.home.length) : path, 200)
        onDeviceChanged: if (device !== "") running = true
        command: ["sh", Quickshell.shellPath("utils/phone.sh"), "folder", device]
        stdout: StdioCollector { onStreamFinished: folder.path = Logic.folder(text, Paths.home, text.match(/^downloads=(.*)$/m)?.[1] ?? "", Phone.current?.name ?? "") }
    }

    SectionHeader { visible: page.running; text: "Nearby" }
    StatusPage {
        visible: page.running && page.near.length === 0 && page.paired.length === 0
        icon: "devices"; title: "No phone found yet"
        description: "Open the KDE Connect app on the phone, with both on the same network. If it stays away, a firewall may be in between: allow the ports 1714 to 1764, TCP and UDP. Guest networks often keep devices apart as well."
    }
    RowGroup {
        visible: page.running
        footer: Phone.state.name !== "" ? "The phone sees this computer as " + Phone.state.name + "." : ""
        Repeater { model: page.near; PhoneRow { required property var modelData; required property int index; device: modelData; settingId: index === 0 && page.paired.length === 0 ? "phone.devices" : "" } }
        ActionRow { label: "Search again"; subtext: page.near.length || !page.paired.length ? "Devices also show up by themselves." : "Nothing else is nearby. Devices also show up by themselves."; buttonText: "Search"; onActivated: Phone.search() }
    }

    SectionHeader { text: "In the shell" }
    RowGroup {
        footer: "With both off, KDE Connect starts only when you open this page. Once started, it runs until you log out."
        ToggleRow {
            settingId: "phone.mark"; settingPath: "phone.mark"
            text: "Phone in the bar"; subtext: "A mark while a paired phone is in reach. Click it for the battery and to ring it or send something."
            checked: Settings.phone.mark
            onToggled: v => Settings.set("phone", "mark", v)
        }
        ToggleRow {
            settingId: "phone.lowBattery"; settingPath: "phone.lowBattery"
            text: "Warn when the phone's battery is low"; subtext: "At 15% and at 5%. KDE Connect may also send a notification of its own."
            checked: Settings.phone.lowBattery
            onToggled: v => Settings.set("phone", "lowBattery", v)
        }
    }
}
