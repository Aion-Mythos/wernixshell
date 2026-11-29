// Keeps the SDDM login screen's colours in step with the shell: whenever the theme changes, the three colours the
// login theme uses are written to ~/.local/state/wernixshell/sddm-theme.conf. packaging/sync-sddm.sh (root) copies it,
// the wallpaper and your face into the theme. Nothing here needs root.
import QtQuick
import Quickshell
import Quickshell.Io
import qs.config
import qs.services

Scope {
    id: root
    readonly property string text: "[General]\nbackground=" + Theme.background + "\naccent=" + Theme.accent + "\ntext=" + Theme.text + "\n"
    onTextChanged: write.restart()
    Component.onCompleted: write.restart()
    Timer { id: write; interval: 1500; onTriggered: if (Settings.ready) file.setText(root.text) }      // waits until a change settles
    FileView { id: file; path: Paths.state + "/sddm-theme.conf"; printErrors: false }
}
