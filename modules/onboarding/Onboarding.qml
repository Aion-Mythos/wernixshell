// The first-run wizard: a small window with six steps (welcome, theme, wallpaper, clock, bar, done). It opens by itself
// the first time the shell runs (a flag file in the state folder, see services/OnboardingState.qml), and again from
// Settings > About > Welcome tour. Every choice is applied at once, so you see it on your desktop as you go; Skip
// leaves everything as it is.
import QtQuick
import Quickshell
import qs.components
import qs.config
import qs.services

FloatingWindow {
    id: win
    visible: OnboardingState.open
    onVisibleChanged: if (!visible && OnboardingState.open) OnboardingState.finish()      // closing the window counts as finishing
    title: "Welcome to Wernix"
    implicitWidth: 760; implicitHeight: 620
    color: Theme.panel

    readonly property var steps: [
        { title: "Welcome", file: "StepWelcome" },
        { title: "Colour theme", file: "StepTheme" },
        { title: "Wallpaper", file: "StepWallpaper" },
        { title: "Clock", file: "StepClock" },
        { title: "Bar", file: "StepBar" },
        { title: "All done", file: "StepDone" }
    ]
    readonly property int last: steps.length - 1
    readonly property int step: OnboardingState.step

    Item {
        anchors { fill: parent; margins: 28 }

        Row {                                                          // progress dots
            id: dots
            anchors { top: parent.top; horizontalCenter: parent.horizontalCenter }
            spacing: 8
            Repeater { model: win.steps; Rectangle { required property int index; width: index === win.step ? 24 : 8; height: 8; radius: 4
                                                      color: index <= win.step ? Theme.accent : Qt.alpha(Theme.text, 0.2)
                                                      Behavior on width { NumberAnimation { duration: Theme.dur(160) } } } }
        }
        Label { id: heading; anchors { top: dots.bottom; topMargin: 22; horizontalCenter: parent.horizontalCenter }
                visible: win.step > 0 && win.step < win.last; text: win.steps[win.step].title; font.pixelSize: 22; font.weight: Font.DemiBold }

        Loader {
            id: body
            anchors { top: dots.bottom; topMargin: win.step > 0 && win.step < win.last ? 70 : 20; bottom: footer.top; bottomMargin: 18; left: parent.left; right: parent.right }
            source: win.steps[win.step].file + ".qml"
        }

        Item {
            id: footer
            anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
            height: 44
            Label { anchors.verticalCenter: parent.verticalCenter; visible: win.step < win.last; text: "Skip for now"; color: Theme.textDim; font.pixelSize: 13
                    TapHandler { onTapped: OnboardingState.finish() } }
            Row {
                anchors.right: parent.right; spacing: 10
                Rectangle { visible: win.step > 0; width: 90; height: 44; radius: 22; color: Theme.surfaceHigh
                            Label { anchors.centerIn: parent; text: "Back" }
                            TapHandler { onTapped: OnboardingState.step = Math.max(0, win.step - 1) } }
                Rectangle { width: 120; height: 44; radius: 22; color: Theme.accent
                            Label { anchors.centerIn: parent; text: win.step === 0 ? "Start" : win.step === win.last ? "Finish" : "Next"; color: Theme.textOnAccent; font.weight: Font.Medium }
                            TapHandler { onTapped: win.step === win.last ? OnboardingState.finish() : OnboardingState.step = win.step + 1 } }
            }
        }
    }
}
