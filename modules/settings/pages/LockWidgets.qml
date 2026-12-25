// Lock Screen > Widgets
import QtQuick
import Quickshell
import Quickshell.Io
import qs.components
import qs.config
import qs.modules.settings
import qs.modules.settings.rows
import qs.services
import "../../../utils/LockPresets.js" as Presets
import "../../../utils/LockStyles.js" as LockStyles

LockBase {
    id: page
    title: "Widgets"

    SectionHeader { text: "Widgets" }
    RowGroup {
        ToggleRow { settingPath: "lock.widgetMedia"; settingId: "lock.widgetMedia"; text: "Music"; subtext: "Cover and controls."
                    checked: Settings.lock.widgetMedia; onToggled: v => page.set("widgetMedia", v) }
        ToggleRow { settingPath: "lock.widgetWeather"; settingId: "lock.widgetWeather"; text: "Weather"
                    checked: Settings.lock.widgetWeather; onToggled: v => page.set("widgetWeather", v) }
        ToggleRow { settingPath: "lock.widgetBattery"; settingId: "lock.widgetBattery"; text: "Battery"
                    checked: Settings.lock.widgetBattery; onToggled: v => page.set("widgetBattery", v) }
        ToggleRow { settingPath: "lock.widgetDate"; settingId: "lock.widgetDate"; text: "Date"; subtext: "Day of the month, big."
                    checked: Settings.lock.widgetDate; onToggled: v => page.set("widgetDate", v) }
        ToggleRow { settingPath: "lock.widgetNotifs"; settingId: "lock.widgetNotifs"; text: "Notifications"
                    checked: Settings.lock.widgetNotifs; onToggled: v => page.set("widgetNotifs", v) }
        ToggleRow { settingPath: "lock.quickToggles"; settingId: "lock.quickToggles"; text: "Quick toggles"; subtext: "Wi-Fi, Bluetooth, DND, volume."
                    checked: Settings.lock.quickToggles; onToggled: v => page.set("quickToggles", v) }
    }

    SectionHeader { text: "Profile" }
    RowGroup {
        NavRow { settingId: "lock.picture"; label: "Your picture"; subtext: "Choose a picture and crop it."; page: "pages/ProfilePicture.qml" }
        ToggleRow { settingPath: "lock.showProfile"; settingId: "lock.showProfile"; text: "Show my face and name"
                    checked: Settings.lock.showProfile; onToggled: v => page.set("showProfile", v) }
        ToggleRow { settingPath: "lock.greeting"; settingId: "lock.greeting"; text: "Greeting"; subtext: "\"Good evening,\" above the name."
                    checked: Settings.lock.greeting; onToggled: v => page.set("greeting", v) }
        TextFieldRow { settingPath: "lock.displayName"; settingId: "lock.displayName"; label: "Name"; subtext: "Empty = your user name."
                       text: Settings.lock.displayName; onAccepted: t => { if (t !== Settings.lock.displayName) Settings.set("lock", "displayName", t); } }
        TextFieldRow { settingPath: "lock.message"; settingId: "lock.message"; label: "Message"; subtext: "A line under your name."
                       text: Settings.lock.message; onAccepted: t => { if (t !== Settings.lock.message) Settings.set("lock", "message", t); } }
    }
}
