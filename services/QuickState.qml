// State of Quick, the Alt+Space search bar: open or not, a query handed in by a script (IPC) and the file the "Open with..."
// picker is for. The bar itself is modules/quick/Quick.qml.
pragma Singleton
import QtQuick
import Quickshell

Singleton {
    property bool open: false
    property string handedQuery: ""        // text a script asked for (ipc call quick query ...); the popup picks it up when it opens
    property var openWith: null            // the file result the app picker is choosing for, or null
    signal queryHanded(string text)
    onOpenChanged: if (!open) handedQuery = ""

    function toggle() { open = !open; }
    function show(text) {
        handedQuery = text ?? "";
        if (open) queryHanded(handedQuery);
        else open = true;
    }
}
