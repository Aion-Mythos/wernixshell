// Lock Screen Studio: everything about how the lock screen looks and behaves. The preview at the top is the real lock
// surface, shrunk, and stays in view while you scroll; every option below changes it at once. Presets can be saved and
// shared.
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

PageBase {
    id: page
    title: "Lock Screen"
    stickyHeight: 270

    readonly property var custom: Settings.lock.customPresets
    readonly property var currentValues: Presets.capture(Settings.lock)
    function set(key, value) { Settings.setMany("lock", { [key]: value, preset: "" }); }      // any change makes the look "custom"
    function apply(p) { Settings.setMany("lock", Object.assign({}, p.values, { preset: p.id })); }
    function saveCurrent(name) {
        const n = name.trim();
        if (n === "") return;
        const entry = { id: "custom-" + Presets.slug(n), name: n, values: page.currentValues };
        Settings.setMany("lock", { customPresets: page.custom.filter(p => p.id !== entry.id).concat([entry]), preset: entry.id });
        Toasts.show("bookmark", "Look saved", n);
    }
    function remove(id) { Settings.setMany("lock", { customPresets: page.custom.filter(p => p.id !== id), preset: "" }); }
    function pct(v) { return Math.round(v * 100) + "%"; }

    Process {
        id: paste
        command: ["wl-paste", "--no-newline"]
        stdout: StdioCollector {
            onStreamFinished: {
                const r = Presets.parse(text, Settings.lock);
                if (!r.ok) { Toasts.show("error", "Could not import", r.error, "warning"); return; }
                const entry = { id: "custom-" + Presets.slug(r.name), name: r.name, values: r.values };
                Settings.setMany("lock", Object.assign({}, r.values, { customPresets: page.custom.filter(p => p.id !== entry.id).concat([entry]), preset: entry.id }));
                Toasts.show("download_done", "Look imported", r.name);
            }
        }
    }

    // ---- the live preview, always in view --------------------------------------------------------------------------
    sticky: Item {
        anchors.fill: parent
        LockPreview { id: preview; anchors { left: parent.left; leftMargin: Math.max(0, (parent.width - 1000) / 2); top: parent.top } width: 480; height: 270 }
        Column {
            anchors { left: preview.right; leftMargin: 20; top: parent.top; right: parent.right; rightMargin: Math.max(0, (parent.width - 1000) / 2) }
            spacing: 10
            Label { text: "Preview"; color: Theme.textDim; font.pixelSize: 13; font.weight: Font.Medium }
            Segmented {
                options: [{ value: "welcome", label: "Welcome" }, { value: "password", label: "Password" }, { value: "saver", label: "Saver" }]
                current: preview.mode; onPicked: v => preview.mode = v
            }
            Flow {
                width: parent.width; spacing: 8
                Repeater {
                    model: [{ id: "lock", icon: "lock", text: "Replay lock-in" }, { id: "unlock", icon: "lock_open", text: "Play unlock" }, { id: "wrong", icon: "error", text: "Wrong password" }]
                    Pill {
                        required property var modelData
                        implicitHeight: 34; padding: 14; color: Theme.surfaceHigh
                        Icon { text: modelData.icon; size: 18; anchors.verticalCenter: parent.verticalCenter }
                        Label { text: modelData.text; font.pixelSize: 13; anchors.verticalCenter: parent.verticalCenter }
                        onClicked: modelData.id === "lock" ? preview.replayLock() : modelData.id === "unlock" ? preview.playUnlock() : preview.wrongPassword()
                    }
                }
            }
            Label { width: parent.width; wrapMode: Text.WordWrap; color: Theme.textDim; font.pixelSize: 12
                    text: "A scaled copy of the real lock screen. Nothing here locks or unlocks anything." }
        }
    }

    // ---- on or off, and presets ----------------------------------------------------------------------------------
    SectionHeader { text: "Lock screen" }
    RowGroup {
        ToggleRow {
            settingPath: "lock.enabled"
            settingId: "lock.enabled"
            text: "Lock screen (experimental)"; subtext: "Uses your login password."
            checked: Settings.lock.enabled
            onToggled: v => Settings.set("lock", "enabled", v)
        }
        ActionRow {
            settingId: "lock.lockNow"
            visible: Settings.lock.enabled
            label: "Lock now"; buttonText: "Lock"
            onActivated: Quickshell.execDetached(["qs", "-c", "wernixshell", "ipc", "call", "lock", "lock"])
        }
    }

    SectionHeader { text: "Presets" }
    RowGroup {
        SelectRow {
            settingId: "lock.preset"
            label: "Look"; subtext: "Apply a ready-made look."
            options: Presets.BUILTIN.map(p => ({ value: p.id, label: p.name })).concat(page.custom.map(p => ({ value: p.id, label: p.name })))
                .concat(Settings.lock.preset === "" ? [{ value: "", label: "Custom" }] : [])
            current: Settings.lock.preset
            onPicked: v => { const p = Presets.find(v, page.custom); if (p) page.apply(p); }
        }
        TextFieldRow {
            settingId: "lock.savePreset"
            label: "Save this look"; subtext: "Type a name, press Enter."
            onAccepted: t => { page.saveCurrent(t); text = ""; }
        }
        ActionRow {
            destructive: true
            visible: page.custom.some(p => p.id === Settings.lock.preset)
            label: "Delete this look"; buttonText: "Delete"
            onActivated: page.remove(Settings.lock.preset)
        }
        ActionRow {
            settingId: "lock.exportPreset"
            label: "Export this look"; subtext: "Copies JSON to the clipboard."
            buttonText: "Copy"
            onActivated: { Quickshell.execDetached(["wl-copy", Presets.toJson(Presets.find(Settings.lock.preset, page.custom)?.name ?? "My look", page.currentValues)]); Toasts.show("content_copy", "Look copied", "Paste it to share."); }
        }
        ActionRow {
            settingId: "lock.importPreset"
            label: "Import a look"; subtext: "Reads JSON from the clipboard."
            buttonText: "Paste"
            onActivated: paste.running = true
        }
    }

    // ---- layout and clock ----------------------------------------------------------------------------------------
    SectionHeader { text: "Layout" }
    RowGroup {
        SelectRow {
            settingPath: "lock.layout"
            settingId: "lock.layout"
            label: "Layout"; subtext: "Card keeps the original look."
            options: [{ value: "centred", label: "Centred" }, { value: "card", label: "Glass card" }]
            current: Settings.lock.layout
            onPicked: v => page.set("layout", v)
        }
    }

    SectionHeader { text: "Clock" }
    RowGroup {
        SelectRow {
            settingPath: "lock.clockStyle"
            settingId: "lock.clockStyle"
            label: "Clock style"; subtext: "Digital, analog, words, poster."
            options: LockStyles.CLOCK_STYLES
            current: Settings.lock.clockStyle
            onPicked: v => page.set("clockStyle", v)
        }
        SelectRow {
            settingPath: "lock.clockFont"
            settingId: "lock.clockFont"
            label: "Clock font"; subtext: "Automatic = the style's own."
            options: LockStyles.FONTS
            current: Settings.lock.clockFont
            onPicked: v => page.set("clockFont", v)
        }
        SliderRow {
            settingPath: "lock.clockScale"
            settingId: "lock.clockScale"
            icon: "format_size"; label: "Clock size"
            valueLabel: page.pct(Settings.lock.clockScale)
            to: 1.6; value: Settings.lock.clockScale
            onMoved: v => page.set("clockScale", Math.max(0.5, Math.round(v * 20) / 20))
        }
        SelectRow {
            settingPath: "lock.clockColor"
            settingId: "lock.clockColor"
            label: "Clock colour"; subtext: "From your theme."
            options: LockStyles.COLOUR_ROLES
            current: Settings.lock.clockColor
            onPicked: v => page.set("clockColor", v)
        }
        SelectRow {
            settingPath: "lock.clockPosition"
            settingId: "lock.clockPosition"
            label: "Clock position"
            options: LockStyles.POSITIONS
            current: Settings.lock.clockPosition
            onPicked: v => page.set("clockPosition", v)
        }
        ToggleRow {
            settingPath: "lock.showDate"
            settingId: "lock.showDate"
            text: "Show the date"
            checked: Settings.lock.showDate
            onToggled: v => page.set("showDate", v)
        }
        ToggleRow {
            settingPath: "lock.showSeconds"
            settingId: "lock.showSeconds"
            text: "Show seconds"; subtext: "Digital and analog clocks."
            checked: Settings.lock.showSeconds
            onToggled: v => page.set("showSeconds", v)
        }
    }

    // ---- background ----------------------------------------------------------------------------------------------
    SectionHeader { text: "Background" }
    RowGroup {
        SelectRow {
            settingPath: "lock.bgSource"
            settingId: "lock.bgSource"
            label: "Background"; subtext: "Wallpaper, a picture or a colour."
            options: [{ value: "wallpaper", label: "Desktop wallpaper" }, { value: "image", label: "Own picture" }, { value: "colour", label: "Theme colour" }]
            current: Settings.lock.bgSource
            onPicked: v => page.set("bgSource", v)
        }
        SelectRow {
            settingPath: "lock.bgImage"
            visible: Settings.lock.bgSource === "image"
            settingId: "lock.bgImage"
            label: "Picture"; subtext: "Yours, or one that ships with Wernix."
            options: [{ value: "", label: "None" }].concat(Wallpapers.images.map(f => ({ value: f, label: f.split("/").pop() })), BundledWallpapers.files.map(f => ({ value: f, label: BundledWallpapers.label(f) })))
            current: Settings.lock.bgImage
            onPicked: v => page.set("bgImage", v)
        }
        SliderRow {
            settingPath: "lock.bgBlur"
            settingId: "lock.bgBlur"
            icon: "blur_on"; label: "Blur"
            valueLabel: page.pct(Settings.lock.bgBlur)
            value: Settings.lock.bgBlur
            onMoved: v => page.set("bgBlur", Math.round(v * 20) / 20)
        }
        SliderRow {
            settingPath: "lock.bgDim"
            settingId: "lock.bgDim"
            icon: "brightness_6"; label: "Dim"
            valueLabel: page.pct(Settings.lock.bgDim)
            to: 0.8; value: Settings.lock.bgDim
            onMoved: v => page.set("bgDim", Math.round(v * 20) / 20)
        }
        SliderRow {
            settingPath: "lock.bgGrain"
            settingId: "lock.bgGrain"
            icon: "grain"; label: "Grain"
            valueLabel: page.pct(Settings.lock.bgGrain / 0.3)
            to: 0.3; value: Settings.lock.bgGrain
            onMoved: v => page.set("bgGrain", Math.round(v * 100) / 100)
        }
        ToggleRow {
            settingPath: "lock.mediaArtBackground"
            settingId: "lock.mediaArtBackground"
            text: "Album art as background"; subtext: "While music plays."
            checked: Settings.lock.mediaArtBackground
            onToggled: v => page.set("mediaArtBackground", v)
        }
    }

    // ---- widgets and privacy ---------------------------------------------------------------------------------------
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

    SectionHeader { text: "Privacy" }
    RowGroup {
        SelectRow {
            settingPath: "lock.notifPrivacy"
            settingId: "lock.notifPrivacy"
            label: "Notifications"; subtext: "What shows while locked."
            options: [{ value: "hidden", label: "Hidden" }, { value: "count", label: "Count only" }, { value: "previews", label: "App and title" }]
            current: Settings.lock.notifPrivacy
            onPicked: v => page.set("notifPrivacy", v)
        }
    }

    // ---- password, profile ---------------------------------------------------------------------------------------
    SectionHeader { text: "Password field" }
    RowGroup {
        SelectRow {
            settingPath: "lock.passwordStyle"
            settingId: "lock.passwordStyle"
            label: "Style"
            options: [{ value: "pill", label: "Pill" }, { value: "underline", label: "Underline" }, { value: "dots", label: "Dots only" }]
            current: Settings.lock.passwordStyle
            onPicked: v => page.set("passwordStyle", v)
        }
        ToggleRow {
            settingPath: "lock.capsWarning"
            settingId: "lock.capsWarning"
            text: "Caps Lock warning"
            checked: Settings.lock.capsWarning
            onToggled: v => page.set("capsWarning", v)
        }
    }

    SectionHeader { text: "Profile" }
    RowGroup {
        ToggleRow { settingPath: "lock.showProfile"; settingId: "lock.showProfile"; text: "Show my face and name"
                    checked: Settings.lock.showProfile; onToggled: v => page.set("showProfile", v) }
        ToggleRow { settingPath: "lock.greeting"; settingId: "lock.greeting"; text: "Greeting"; subtext: "\"Good evening,\" above the name."
                    checked: Settings.lock.greeting; onToggled: v => page.set("greeting", v) }
        TextFieldRow { settingPath: "lock.displayName"; settingId: "lock.displayName"; label: "Name"; subtext: "Empty = your user name."
                       text: Settings.lock.displayName; onAccepted: t => { if (t !== Settings.lock.displayName) Settings.set("lock", "displayName", t); } }
        TextFieldRow { settingPath: "lock.message"; settingId: "lock.message"; label: "Message"; subtext: "A line under your name."
                       text: Settings.lock.message; onAccepted: t => { if (t !== Settings.lock.message) Settings.set("lock", "message", t); } }
    }

    // ---- animations, monitors, screensaver, fingerprint ------------------------------------------------------------
    SectionHeader { text: "Animations" }
    RowGroup {
        SelectRow {
            settingPath: "lock.enterAnim"
            settingId: "lock.enterAnim"
            label: "Locking"; subtext: "Off when animations are off."
            options: [{ value: "blur", label: "Blur and scale in" }, { value: "fade", label: "Fade in" }, { value: "none", label: "None" }]
            current: Settings.lock.enterAnim
            onPicked: v => { page.set("enterAnim", v); preview.replayLock(); }
        }
        SelectRow {
            settingPath: "lock.unlockAnim"
            settingId: "lock.unlockAnim"
            label: "Unlocking"
            options: [{ value: "slide", label: "Slide up" }, { value: "dissolve", label: "Dissolve" }, { value: "zoom", label: "Zoom" }, { value: "none", label: "None" }]
            current: Settings.lock.unlockAnim
            onPicked: v => { page.set("unlockAnim", v); preview.playUnlock(); }
        }
    }

    SectionHeader { text: "Monitors" }
    RowGroup {
        SelectRow {
            settingPath: "lock.monitors"
            settingId: "lock.monitors"
            label: "Full screen on"; subtext: "Others show the clock only."
            options: [{ value: "primary", label: "Main monitor" }, { value: "all", label: "All monitors" }]
            current: Settings.lock.monitors
            onPicked: v => page.set("monitors", v)
        }
    }

    SectionHeader { text: "Screensaver" }
    RowGroup {
        ToggleRow {
            settingPath: "lock.screensaver"
            settingId: "lock.screensaver"
            text: "Screensaver"; subtext: "A dim, drifting clock."
            checked: Settings.lock.screensaver
            onToggled: v => page.set("screensaver", v)
        }
        SelectRow {
            settingPath: "lock.screensaverMinutes"
            visible: Settings.lock.screensaver
            settingId: "lock.screensaverMinutes"
            label: "Start after"
            options: [1, 2, 5, 10, 15, 30].map(n => ({ value: n, label: n + (n === 1 ? " minute" : " minutes") }))
            current: Settings.lock.screensaverMinutes
            onPicked: v => page.set("screensaverMinutes", v)
        }
    }

    SectionHeader { text: "Fingerprint" }
    RowGroup {
        ToggleRow {
            settingPath: "lock.fingerprint"
            settingId: "lock.fingerprint"
            text: "Fingerprint"; subtext: "Extra. The password still works."
            checked: Settings.lock.fingerprint
            onToggled: v => Settings.set("lock", "fingerprint", v)
        }
        InfoRow { label: "Needs"; subtext: "fprintd, an enrolled finger, install-fprint.sh." }
    }
}
