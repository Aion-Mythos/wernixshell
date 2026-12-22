// About > Advanced: where the shell and its settings live on disk, and the credits and licences.
import QtQuick
import qs.components
import Quickshell
import qs.config
import qs.modules.settings
import qs.modules.settings.rows
import qs.services

PageBase {
    id: page
    title: "Advanced"
    readonly property string shellDir: Quickshell.shellPath(".").replace(/\/\.?$/, "")

    SectionHeader { text: "Files" }
    RowGroup {
        InfoRow { settingId: "about.about"; label: "Settings file"; subtext: "shell.json" }
        InfoRow { label: "Shell folder"; subtext: page.shellDir }
        InfoRow { label: "Backup"; subtext: "shell.json.backup" }
    }

    SectionHeader { text: "Credits and licences" }
    RowGroup {
        InfoRow { label: "Licence"; value: "GPL-3.0-only"; subtext: "CREDITS.md, licenses/" }
        InfoRow { label: "Ideas from"; subtext: "Caelestia, end-4. Ideas only." }
        InfoRow { label: "Fonts"; subtext: "OFL / Apache 2.0." }
        InfoRow { label: "Anurati"; subtext: "Not bundled." }
        InfoRow { label: "Icons"; subtext: "Material Symbols." }
        InfoRow { label: "Colours"; subtext: "matugen and theme authors." }
    }
}
