// Questions to Hyprland over its request socket, for what must be known right now: Quickshell's own lists are only as
// fresh as their last refresh, and do not say when a new one is in. One small connection per question, no process.
pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io

Singleton {
    id: root

    // ask(["j/clients", "j/cursorpos"], answers => ...): the answers parsed, in the same order; null for one that failed.
    function ask(questions, done) {
        const answers = questions.map(() => null);
        let left = questions.length;
        questions.forEach((question, i) => one.createObject(root, { question, path: Hyprland.requestSocketPath, answered: text => {
            try { answers[i] = JSON.parse(text); } catch (e) {}
            if (--left === 0) done(answers);
        } }).connected = true);
    }
    Component {
        id: one
        Socket {
            id: link
            property string question
            property var answered
            property string text: ""
            property bool over: false
            function finish() { if (over) return; over = true; answered(text); destroy(); }
            parser: SplitParser { splitMarker: ""; onRead: data => link.text += data }
            onConnectionStateChanged: if (connected) { write(question); flush(); } else finish()      // Hyprland hangs up after its answer
            onError: finish()
        }
    }
}
