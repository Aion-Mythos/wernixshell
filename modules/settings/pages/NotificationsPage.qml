// Notifications: Do Not Disturb (runtime only), default popup time and clearing the saved history.
import QtQuick
import qs.components
import qs.config
import qs.modules.settings
import qs.modules.settings.rows
import qs.services

PageBase {
    title: "Notifications"

    SectionHeader { text: "Popups" }
    RowGroup {
        ToggleRow {
            settingId: "not.dnd"
            text: "Do Not Disturb"; subtext: "Hide popups. Notifications are still saved in the history. Resets when the shell restarts."
            checked: Notifs.dnd
            onToggled: v => Notifs.dnd = v
        }
        SelectRow {
            settingId: "not.time"
            label: "Popup time"; subtext: "How long a popup stays when the app doesn't say. Critical ones stay until dismissed."
            options: [3, 5, 10, 15].map(n => ({ value: n, label: n + " seconds" }))
            current: Settings.notifications.timeout
            onPicked: v => Settings.set("notifications", "timeout", v)
        }
    }

    SectionHeader { text: "History" }
    RowGroup {
        ActionRow {
            settingId: "not.history"
            label: "Saved notifications"; subtext: Notifs.history.length + " saved"
            buttonText: "Clear"
            onActivated: Notifs.clearAll()
        }
    }
}
