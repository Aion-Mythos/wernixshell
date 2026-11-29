// About: what this shell is, the machine it runs on, the software versions, handy links and the credits.
// The facts are read once when the page opens by one small shell script; nothing here runs in the background.
import QtQuick
import Quickshell
import Quickshell.Io
import qs.components
import qs.config
import qs.modules.settings
import qs.modules.settings.rows
import qs.services

PageBase {
    id: page
    title: "About"

    // key -> value, filled by the script below.
    property var info: ({})
    function val(k, fallback) { return info[k] && info[k] !== "" ? info[k] : (fallback ?? "…"); }
    readonly property string shellDir: Quickshell.shellPath(".").replace(/\/\.?$/, "")
    readonly property string repoUrl: "https://github.com/Aion-Mythos/wernixshell"

    Process {
        id: probe
        running: true                    // once, when the page is created
        command: ["sh", "-c", `
            . /etc/os-release
            echo "os=$PRETTY_NAME"
            echo "kernel=$(uname -r)"
            echo "host=$(hostname)"
            echo "model=$(cat /sys/devices/virtual/dmi/id/product_name 2>/dev/null)"
            echo "gpu=$(lspci -mm 2>/dev/null | grep -Ei 'vga|3d|display' | head -2 | cut -d'"' -f6 | paste -sd'/')"
            echo "pkgs=$(pacman -Qq 2>/dev/null | wc -l)"
            echo "hypr=$(hyprctl version 2>/dev/null | head -1 | cut -d' ' -f2)"
            echo "qs=$(quickshell --version 2>/dev/null | cut -d' ' -f2)"
            echo "ver=v$(cat '${page.shellDir}/VERSION' 2>/dev/null || echo dev)"
            echo "build=$(git -C '${page.shellDir}' rev-parse --short HEAD 2>/dev/null)$(git -C '${page.shellDir}' diff --quiet 2>/dev/null || echo ' (modified)')"
            echo "shell=$(basename "$SHELL")"
            echo "qt=$(pacman -Q qt6-base 2>/dev/null | cut -d' ' -f2 | cut -d- -f1)"
        `]
        stdout: StdioCollector {
            onStreamFinished: {
                const out = {};
                for (const line of text.split("\n")) { const i = line.indexOf("="); if (i > 0) out[line.slice(0, i)] = line.slice(i + 1).trim(); }
                page.info = out;
            }
        }
    }

    readonly property string screens: Quickshell.screens.map(s => s.width + "×" + s.height).join(", ")
    readonly property string memory: SystemStats.memoryTotalGb > 0 ? SystemStats.memoryTotalGb.toFixed(1) + " GiB" : "…"
    readonly property string disk: SystemStats.diskTotalGb > 0 ? SystemStats.diskTotalGb.toFixed(0) + " GB" : "…"
    // Plain text for "Copy system info".
    readonly property string report: [
        "Wernix Shell " + val("ver", "?"),
        "OS: " + val("os"), "Kernel: " + val("kernel"), "Host: " + val("model"),
        "CPU: " + (SystemStats.cpuName || "…"), "GPU: " + val("gpu"), "Memory: " + memory, "Disk: " + disk,
        "Display: " + screens, "Packages: " + val("pkgs"), "Uptime: " + (SystemStats.uptime || "…"),
        "Hyprland: " + val("hypr"), "Quickshell: " + val("qs"), "Qt: " + val("qt")
    ].join("\n")

    AboutHero { version: page.val("ver", ""); chips: [page.val("ver", "dev"), "GPL-3.0-only", "Quickshell " + page.val("qs", "")] }

    SectionHeader { text: "This machine" }
    RowGroup {
        InfoRow { label: "Operating system"; value: page.val("os") }
        InfoRow { label: "Device"; value: page.val("model") }
        InfoRow { label: "Kernel"; value: page.val("kernel") }
        InfoRow { label: "Processor"; value: SystemStats.cpuName || "…" }
        InfoRow { label: "Graphics"; value: page.val("gpu") }
        InfoRow { label: "Memory"; value: page.memory }
        InfoRow { label: "Disk"; value: page.disk; subtext: "The root filesystem." }
        InfoRow { label: "Display"; value: page.screens }
        InfoRow { label: "Packages"; value: page.val("pkgs"); subtext: "Installed with pacman." }
        InfoRow { label: "Uptime"; value: SystemStats.uptime || "…" }
    }

    SectionHeader { text: "Software" }
    RowGroup {
        InfoRow { label: "Wernix Shell"; value: page.val("ver", "dev"); subtext: page.val("build", "") !== "" ? "Build " + page.val("build", "") : "Release version" }
        InfoRow { label: "Quickshell"; value: page.val("qs") }
        InfoRow { label: "Qt"; value: page.val("qt") }
        InfoRow { label: "Hyprland"; value: page.val("hypr") }
        InfoRow { label: "Login shell"; value: page.val("shell") }
    }

    SectionHeader { text: "Actions" }
    RowGroup {
        ActionRow { settingId: "about.copy"; label: "Copy system info"; subtext: "Puts the details above on the clipboard, ready to paste into a bug report."
                    buttonText: "Copy"; accent: true; onActivated: { Quickshell.execDetached(["wl-copy", page.report]); Toasts.show("content_copy", "System info copied", ""); } }
        ActionRow { settingId: "about.config"; label: "Open the config folder"; subtext: "~/.config/wernixshell, where shell.json lives."
                    buttonText: "Open"; onActivated: Quickshell.execDetached(["xdg-open", Quickshell.env("HOME") + "/.config/wernixshell"]) }
        ActionRow { settingId: "about.source"; label: "Source code"; subtext: "Issues and releases on GitHub."
                    buttonText: "Open"; onActivated: Quickshell.execDetached(["xdg-open", page.repoUrl]) }
        ActionRow { settingId: "about.restart"; label: "Restart the shell"; subtext: "Reloads Wernix Shell. Needed after adding fonts or new files."
                    buttonText: "Restart"; onActivated: Quickshell.reload(true) }
    }

    SectionHeader { text: "Files" }
    RowGroup {
        InfoRow { settingId: "about.about"; label: "Settings file"; subtext: "~/.config/wernixshell/shell.json. Unknown keys are kept." }
        InfoRow { label: "Shell folder"; subtext: page.shellDir }
        InfoRow { label: "Backup"; subtext: "shell.json.backup is made once before the first change." }
    }

    SectionHeader { text: "Credits and licences" }
    RowGroup {
        InfoRow { label: "Licence"; value: "GPL-3.0-only"; subtext: "Credits: CREDITS.md. Licences: licenses/." }
        InfoRow { label: "Ideas from"; subtext: "Caelestia and end-4 dots-hyprland (GPL-3.0). Ideas only, no code." }
        InfoRow { label: "Fonts"; subtext: "Bundled under the SIL Open Font License or Apache 2.0." }
        InfoRow { label: "Anurati"; subtext: "Personal-use font. You install it; it is not bundled." }
        InfoRow { label: "Icons"; subtext: "Material Symbols Rounded (Apache 2.0)." }
        InfoRow { label: "Colours"; subtext: "Made with matugen. Theme palettes by their authors." }
    }
}
