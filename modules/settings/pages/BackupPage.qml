// About > Back up and restore: save the settings and your own themes to one file, and bring one back. The file is looked
// into first: what it holds is shown here and nothing changes until you say so.
import QtQuick
import QtQuick.Dialogs
import Quickshell
import qs.components
import qs.config
import qs.modules.settings
import qs.modules.settings.rows
import qs.services

PageBase {
    id: page
    title: "Back up and restore"
    readonly property var found: Backup.preview
    function when(iso) { return iso === "" ? "Unknown" : Qt.formatDateTime(new Date(iso), "d MMMM yyyy, " + Settings.timeFormat); }
    function layoutName(id) { return id === "beginner" ? "Beginner Friendly" : id === "ricer" ? "Ricer's Dream" : "Not in the file"; }
    function themeNames(list) { return list.length > 6 ? list.slice(0, 6).join(", ") + " and " + (list.length - 6) + " more" : list.join(", "); }

    FileDialog {
        id: dialog
        title: "Choose a backup"
        currentFolder: Paths.url(Backup.savedPath !== "" ? Backup.savedPath.replace(/\/[^\/]*$/, "") : Paths.home)
        nameFilters: ["Backups (*.json)", "All files (*)"]
        onAccepted: Backup.check(decodeURIComponent(String(selectedFile).replace(/^file:\/\//, "")), false)
    }

    SectionHeader { visible: page.found === null; text: "Back up" }
    RowGroup {
        visible: page.found === null
        ActionRow {
            settingId: "about.backup"
            label: "Save a backup"; subtext: "One readable file in your Documents folder, to keep or to share."
            buttonText: "Save"; accent: true
            onActivated: Backup.save("")
        }
        ActionRow {
            visible: Backup.savedPath !== ""
            label: "Saved"; subtext: Backup.shorten(Backup.savedPath)
            buttonText: "Open folder"
            onActivated: Quickshell.execDetached(["xdg-open", Backup.savedPath.replace(/\/[^\/]*$/, "") || "/"])
        }
        InfoRow { visible: Backup.error !== "" && Backup.errorOf === "save"; label: "No backup was saved"; subtext: Backup.error }
    }

    SectionHeader { visible: page.found === null; text: "Restore" }
    RowGroup {
        visible: page.found === null
        ActionRow {
            settingId: "about.restore"
            label: "Restore from a file"; subtext: "Shows what is in it first, then asks."
            buttonText: "Choose"
            onActivated: dialog.open()
        }
        InfoRow { visible: Backup.error !== "" && Backup.errorOf === "restore"; label: "Nothing was changed"; subtext: Backup.error }
        ActionRow {
            visible: Backup.undoInfo !== null
            label: "Undo the restore"; subtext: "Back to how it was on " + page.when(Backup.undoInfo?.date ?? "") + ". Settings you changed since then go back too."
            buttonText: "Undo"
            onActivated: Backup.undo()
        }
    }

    SectionHeader { visible: page.found !== null; text: "Restore this backup?"; description: page.found?.name ?? "" }
    RowGroup {
        visible: page.found !== null
        InfoRow { label: "Made"; value: page.when(page.found?.date ?? ""); subtext: page.found?.shellVersion ? "With Wernix Shell " + page.found.shellVersion : "" }
        InfoRow { label: "Layout"; value: page.layoutName(page.found?.layout ?? "") }
        InfoRow { label: "Theme"; value: page.found?.theme || "One this version does not have" }
        InfoRow { visible: (page.found?.themes.length ?? 0) > 0
                  label: page.found?.themes.length === 1 ? "1 own theme" : (page.found?.themes.length ?? 0) + " own themes"; subtext: page.themeNames(page.found?.themes ?? [])
                  value: page.found?.added ? page.found.added + " new" : "Already here" }
        InfoRow { label: "Settings that will change"; value: String(page.found?.count ?? 0)
                  subtext: page.found?.ignored ? page.found.ignored + " more could not be used and are skipped." : "" }
        InfoRow { visible: (page.found?.warnings.length ?? 0) > 0; label: "Good to know"; subtext: page.found?.warnings.join("\n") ?? "" }
    }
    Row {
        visible: page.found !== null
        x: 16; topPadding: 8; spacing: 10
        SettingsButton { icon: "check"; text: "Restore"; kind: "primary"; onClicked: Backup.restore() }
        SettingsButton { icon: "close"; text: "Cancel"; onClicked: Backup.cancel() }
    }

    SectionHeader { text: "What the file holds" }
    RowGroup {
        footer: "Whatever is left out stays as it is on the computer you restore on. Fonts go by name, so a font that is missing there is replaced."
        InfoRow { label: "In the file"; subtext: "The layout, bar, dock, taskbar, dashboard, lock screen, sounds, fonts, times and every other choice in Settings. The apps you pinned, starred or hid. The themes you made." }
        InfoRow { label: "Left out: private"; subtext: "Where you are, your name, picture and lock screen message, passwords, tasks, notes, notifications, clipboard and app times." }
        InfoRow { label: "Left out: only for this computer"; subtext: "Wallpapers and folders, screen resolutions, the fingerprint option, your own terminal command and search address." }
    }
}
