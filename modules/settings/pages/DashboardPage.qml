// Dashboard: how it looks, what is behind it and what is on it, with a live picture that follows every choice.
import QtQuick
import qs.components
import qs.config
import qs.modules.settings
import qs.modules.settings.rows
import qs.services

PageBase {
    id: page
    title: "Dashboard"
    stickyHeight: 264
    function put(key, value) { Settings.set("dashboard", key, value); }

    sticky: DashboardPreview { width: 456; height: 264; anchors.horizontalCenter: parent.horizontalCenter }

    RowGroup {
        ActionRow { settingId: "dashboard.open"; label: "Open the dashboard"; subtext: "See it over the whole screen."; buttonText: "Open"; accent: true
                    onActivated: DashboardState.open = true }
    }

    SectionHeader { text: "Look" }
    Grid {
        id: looks
        width: parent.width; columns: 3; spacing: 12
        Repeater {
            model: [{ look: "hexagons", name: "Hexagons" }, { look: "dial", name: "Hexagon dial" }, { look: "block", name: "Block" },
                    { look: "plain", name: "Plain" }, { look: "stacked", name: "Stacked" }, { look: "analogNumbered", name: "Round dial" },
                    { look: "wordEn", name: "Words" }, { look: "wordUr", name: "Words, Urdu" }, { look: "posterOutline", name: "Outline" }]
            LookCard { required property var modelData; look: modelData.look; name: modelData.name; width: (looks.width - 24) / 3; height: 164 }
        }
    }
    RowGroup {
        SelectRow {
            settingPath: "dashboard.background"; settingId: "dashboard.background"
            label: "Background"
            subtext: ({ glass: "Your wallpaper, blurred.", honeycomb: "A honeycomb that lights up where the pointer goes.", cover: "The cover of the song, blurred. Your wallpaper while nothing plays." })[current] ?? ""
            options: [{ value: "honeycomb", label: "Honeycomb" }, { value: "glass", label: "Glass" }, { value: "cover", label: "Song cover" }]
            current: Settings.dashboard.background
            onPicked: v => page.put("background", v)
        }
        ToggleRow { settingPath: "dashboard.waves"; settingId: "dashboard.waves"; text: "Move with the music"; subtext: "Hexagons along the bottom, while something plays."
                    checked: Settings.dashboard.waves; onToggled: v => page.put("waves", v) }
    }

    SectionHeader { text: "What is on it" }
    RowGroup {
        SelectRow {
            settingPath: "dashboard.side"; settingId: "dashboard.side"
            label: "Beside the time"
            options: [{ value: "auto", label: "Music, or the weather" }, { value: "weather", label: "The week's weather" }, { value: "graphs", label: "Live graphs" },
                      { value: "programs", label: "Busiest programs" }, { value: "apps", label: "App time today" }, { value: "none", label: "Nothing" }]
            current: Settings.dashboard.side
            onPicked: v => page.put("side", v)
        }
        ToggleRow { settingPath: "dashboard.lyrics"; settingId: "dashboard.lyrics"; text: "Lyrics"; subtext: "Under the song, when there are any."
                    checked: Settings.dashboard.lyrics; onToggled: v => page.put("lyrics", v) }
        ToggleRow { settingPath: "dashboard.next"; settingId: "dashboard.next"; text: "What is next today"; subtext: "Your tasks and events."
                    checked: Settings.dashboard.next; onToggled: v => page.put("next", v) }
        ToggleRow { settingPath: "dashboard.figures"; settingId: "dashboard.figures"; text: "Computer figures"; subtext: "Processor, memory, temperature and battery."
                    checked: Settings.dashboard.figures; onToggled: v => page.put("figures", v) }
        ToggleRow { settingPath: "dashboard.user"; settingId: "dashboard.user"; text: "User profile"; subtext: "Your picture and name above the clock."
                    checked: Settings.dashboard.user; onToggled: v => page.put("user", v) }
    }

    SectionHeader { visible: !Theme.beginner; text: "Opening it" }
    RowGroup {
        visible: !Theme.beginner
        ToggleRow { settingPath: "bar.topButton"; settingId: "bar.topButton"; text: "Top middle button"; subtext: "A small button at the top middle of the screen."
                    checked: Settings.bar.topButton; onToggled: v => Settings.set("bar", "topButton", v) }
    }
}
