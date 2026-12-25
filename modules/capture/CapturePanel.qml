// What is in the capture menu: Screenshot, Record and Colour, as big choices down the drawer. While a recording runs,
// Record shows its time and a Stop button. A group whose program is missing is dimmed and says what to install. Tab moves
// through the choices in order and the arrow keys by position; both skip the ones that can't be used (hidden or disabled).
import QtQuick
import qs.components
import qs.config
import qs.modules.settings
import qs.services

Item {
    id: panel
    readonly property int big: height > 780 ? 96 : 60      // the screenshot choices shrink on a short screen

    function focusFirst() {
        (([shotArea, recordArea, stop, pick].find(c => c.enabled && c.visible)) ?? panel).forceActiveFocus();
    }
    // The choice with the focus may just have gone (Record becomes Stop), or the first one may just have become usable.
    readonly property string usable: [Capture.canShoot, Capture.canRecord, Capture.canPick, Capture.unfinished].join()
    onUsableChanged: Qt.callLater(focusFirst)

    Column {
        id: groups
        width: parent.width
        spacing: panel.height > 780 ? 32 : 16

        CaptureGroup {
            title: "Screenshot"
            missing: Capture.canShoot ? "" : "Install grim and slurp"
            CaptureChoice {
                id: shotArea
                width: groups.width; height: panel.big; icon: "crop"; text: "Area"
                KeyNavigation.down: shotWindow
                onChosen: Capture.shoot("area")
            }
            CaptureChoice {
                id: shotWindow
                width: groups.width; height: panel.big; icon: "select_window"; text: "Window"
                KeyNavigation.up: shotArea; KeyNavigation.down: shotScreen
                onChosen: Capture.shoot("window")
            }
            CaptureChoice {
                id: shotScreen
                width: groups.width; height: panel.big; icon: "monitor"; text: "Screen"
                KeyNavigation.up: shotWindow; KeyNavigation.down: recordArea
                onChosen: Capture.shoot("screen")
            }
        }

        CaptureGroup {
            title: "Record"
            missing: Capture.canRecord || Capture.unfinished ? "" : "Install gpu-screen-recorder and slurp"
            dimmed: Capture.busy && !Capture.unfinished
            Row {
                visible: !Capture.unfinished
                spacing: 8
                CaptureChoice {
                    id: recordArea
                    width: (groups.width - 8) / 2; icon: "crop"; text: "Area"
                    KeyNavigation.right: recordScreen; KeyNavigation.up: shotScreen; KeyNavigation.down: sound
                    onChosen: Capture.record("area")
                }
                CaptureChoice {
                    id: recordScreen
                    width: recordArea.width; icon: "monitor"; text: "Screen"
                    KeyNavigation.left: recordArea; KeyNavigation.up: shotScreen; KeyNavigation.down: sound
                    onChosen: Capture.record("screen")
                }
            }
            Column {
                visible: Capture.unfinished
                width: parent.width
                spacing: 8
                Row {
                    spacing: 12
                    Hex { anchors.verticalCenter: parent.verticalCenter; size: 20; fill: Theme.error }
                    Label { text: Capture.recording ? Capture.time : Capture.finishing ? "Finishing…" : "Starting…"; font.family: Theme.fontTitle; font.pixelSize: 44 }
                }
                CaptureChoice {
                    id: stop
                    width: parent.width; icon: "stop"; text: "Stop"
                    visible: !Capture.finishing; usable: true          // also while it is still starting
                    KeyNavigation.up: shotScreen; KeyNavigation.down: pick
                    onChosen: { Capture.stop(); Capture.open = false; }
                }
            }
            CaptureChoice {
                id: sound
                visible: !Capture.unfinished
                solid: false
                width: parent.width
                KeyNavigation.up: recordArea; KeyNavigation.down: pick
                onChosen: Settings.set("capture", "sound", !Settings.capture.sound)
                Column {
                    anchors { left: parent.left; leftMargin: 16; right: toggle.left; rightMargin: 12; verticalCenter: parent.verticalCenter }
                    spacing: 2
                    Label { text: "Record sound"; font.pixelSize: 15 }
                    Label { width: parent.width; wrapMode: Text.Wrap; text: "What the computer plays, not the microphone"; color: Theme.textDim }
                }
                SettingsSwitch { id: toggle; anchors { right: parent.right; rightMargin: 16; verticalCenter: parent.verticalCenter } checked: Settings.capture.sound }
            }
        }

        CaptureGroup {
            title: "Colour"
            missing: Capture.canPick ? "" : "Install hyprpicker"
            CaptureChoice {
                id: pick
                width: parent.width; icon: "palette"; text: "Pick a colour"
                KeyNavigation.up: sound
                onChosen: Capture.pick()
            }
        }
    }
}
