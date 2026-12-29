// The first-run wizard: a small window with steps (welcome, layout, theme, wallpaper, clock, bar, done), listed on an accent
// rail like the Settings window's. It opens by itself the first time the shell runs (a flag file in the state folder, see
// services/OnboardingState.qml), and again from Settings > About > Welcome tour. Every choice is applied at once, so you
// see it on your desktop as you go; Skip leaves everything as it is.
import QtQuick
import Quickshell
import qs.components
import qs.config
import qs.modules.settings
import qs.services
import "../../utils/Layout.js" as Layout

FloatingWindow {
    id: win
    visible: OnboardingState.open
    onVisibleChanged: if (!visible && OnboardingState.open) OnboardingState.finish()      // closing the window counts as finishing
    title: "Welcome to Wernix"
    implicitWidth: 900; implicitHeight: 640
    color: Theme.panel

    readonly property var steps: Layout.steps([
        { title: "Welcome", file: "StepWelcome" },
        { title: "Layout", file: "StepLayout" },
        { title: "Colour theme", file: "StepTheme" },
        { title: "Wallpaper", file: "StepWallpaper" },
        { title: "Clock", file: "StepClock" },
        { title: "Bar", file: "StepBar" },
        { title: "All done", file: "StepDone" }
    ], Settings.shell.layout)
    readonly property int last: steps.length - 1
    readonly property int step: OnboardingState.step
    readonly property bool middle: step > 0 && step < last      // the first and last steps have their own big title

    Shortcut { sequence: "Escape"; onActivated: OnboardingState.finish() }

    Rectangle {                                                      // the rail: where you are
        id: rail
        width: 200; height: parent.height
        color: Theme.accent
        WernixMark { x: 24; y: 24; size: 48; ring: Theme.textOnAccent; core: Theme.textOnAccent }
        Column {
            x: 12; y: 104; width: parent.width - 12; spacing: 2
            Repeater {
                model: win.steps
                Item {
                    id: entry
                    required property var modelData
                    required property int index
                    readonly property bool on: index === win.step
                    width: parent.width; height: 40
                    CutShape { visible: entry.on; anchors.fill: parent; topLeft: 12; bottomLeft: 12; fill: Theme.panel; line: "transparent" }
                    Hex { x: 12; anchors.verticalCenter: parent.verticalCenter; size: 14; lineWidth: 2
                          line: entry.on ? Theme.accent : Theme.textOnAccent
                          fill: entry.index < win.step ? Theme.textOnAccent : entry.on ? Theme.accent : "transparent" }
                    Label { x: 38; anchors.verticalCenter: parent.verticalCenter; text: entry.modelData.title
                            color: entry.on ? Theme.text : Theme.textOnAccent; font.weight: entry.on ? Font.Bold : Font.Medium }
                }
            }
        }
    }

    Item {
        anchors { left: rail.right; right: parent.right; top: parent.top; bottom: parent.bottom; margins: 28 }

        Label { id: heading; visible: win.middle; text: win.steps[win.step].title; font.family: Theme.fontTitle; font.pixelSize: 44 }

        Loader {
            anchors { top: parent.top; topMargin: win.middle ? 78 : 0; bottom: footer.top; bottomMargin: 18; left: parent.left; right: parent.right }
            source: win.steps[win.step].file + ".qml"
        }

        Item {
            id: footer
            anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
            height: 34
            SettingsButton { visible: win.step < win.last; text: "Skip for now"; onClicked: OnboardingState.finish() }
            Row {
                anchors.right: parent.right; spacing: 10
                SettingsButton { visible: win.step > 0; text: "Back"; onClicked: OnboardingState.step = Math.max(0, win.step - 1) }
                SettingsButton { kind: "primary"; implicitWidth: 140; text: win.step === 0 ? "Start" : win.step === win.last ? "Finish" : "Next"
                                 onClicked: win.step === win.last ? OnboardingState.finish() : OnboardingState.step = win.step + 1 }
            }
        }
    }
}
