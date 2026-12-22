// The connection to wernixd, the file-search daemon (https://github.com/Aion-Mythos/quick). It listens on a Unix socket,
// $XDG_RUNTIME_DIR/wernixd.sock, and speaks one JSON object per line. Quick asks it for files and folders and tells it
// what you opened so favourites rise. See docs/quick.md. If the daemon is not running, `connected` stays false and the
// rest of Quick keeps working.
pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: daemon

    readonly property string path: (Quickshell.env("XDG_RUNTIME_DIR") || "/run/user/" + Quickshell.env("UID")) + "/wernixd.sock"
    property int users: 0                       // how many views want the connection (Quick while open, the Settings page)
    readonly property bool wanted: users > 0
    readonly property bool connected: socket.connected
    property bool triedAndFailed: false         // we tried to connect and nobody answered: show the "not running" hint
    property var status: null                   // { files, dirs, indexing, watching, version } from the last status request
    property var results: []                    // the last answer to a search: [{ path, name, kind, score, mtime, size, hl }]
    property string resultsFor: ""              // the query those results answer
    property real tookUs: -1                    // how long the daemon took for them (microseconds)
    property bool searching: false              // a search is out and its answer has not arrived
    property string reindexError: ""            // why the last "reindex" failed ("unknown command" on a wernixd that has no such command)

    property int lastId: 0
    property int lastSearchId: 0                // the newest search: only its answer counts (status polls and "opened" don't count)
    property var kinds: ({})                    // request id -> what it was ("search", "status", "reindex", "opened")
    property string wantedQuery: ""
    property string sentQuery: ""

    function ref() { users++; }
    function unref() { users = Math.max(0, users - 1); }
    onWantedChanged: {
        if (wanted) connect();
        else { socket.connected = false; retry.stop(); }
    }
    function connect() { triedAndFailed = false; socket.connected = true; retry.restart(); }

    // Look for files and folders. Typing is debounced so the daemon sees one request per pause, not one per key.
    function search(query) {
        wantedQuery = query;
        if (query.trim() === "") { debounce.stop(); results = []; resultsFor = ""; searching = false; tookUs = -1; return; }
        debounce.restart();
    }
    Timer {
        id: debounce
        interval: 45
        onTriggered: daemon.sendSearch()
    }
    function sendSearch() {
        if (!connected) return;
        searching = true;
        sentQuery = wantedQuery;
        lastSearchId = send("search", { query: wantedQuery, limit: 24, kind: "any" });
    }

    // wernixd rejects a request without an id, so "opened" goes through send() like everything else.
    function opened(file) { if (connected) send("opened", { path: file }); }
    function refreshStatus() { if (connected) send("status", {}); }
    function reindex() { if (connected) { reindexError = ""; send("reindex", {}); } }

    function send(cmd, fields) {
        const id = ++lastId;
        kinds[id] = cmd;
        socket.write(JSON.stringify(Object.assign({ id: id, cmd: cmd }, fields)) + "\n");
        socket.flush();
        return id;
    }

    function handle(line) {
        let msg;
        try { msg = JSON.parse(line); } catch (e) { return; }
        const kind = kinds[msg.id];
        delete kinds[msg.id];
        if (msg.ok === false) {
            if (kind === "reindex") reindexError = msg.error ?? "error";
            if (kind === "search" && msg.id === lastSearchId) searching = false;
            return;
        }
        if (kind === "search") {
            // Only the answer to the newest question counts; a slow older one is dropped.
            if (msg.id !== lastSearchId) return;
            results = msg.results ?? [];
            resultsFor = sentQuery;
            tookUs = msg.took_us ?? -1;
            searching = false;
        } else if (kind === "status") {
            status = { files: msg.files ?? 0, dirs: msg.dirs ?? 0, indexing: msg.indexing === true, watching: msg.watching ?? 0, version: msg.version ?? "" };
        } else if (kind === "reindex") {
            reindexError = "";
            refreshStatus();
        }
    }

    Socket {
        id: socket
        path: daemon.path
        parser: SplitParser { onRead: line => daemon.handle(line) }
        onConnectedChanged: {
            // `daemon.connected` follows this property a moment later, so ask for the status and any waiting search after it has.
            if (connected) { daemon.triedAndFailed = false; Qt.callLater(() => { daemon.refreshStatus(); if (daemon.wantedQuery !== "") daemon.sendSearch(); }); }
            else daemon.status = null;
        }
        onError: daemon.triedAndFailed = true
    }
    // While someone wants the daemon and it is not there, knock again every few seconds (it may be started later). While
    // connected, keep the status fresh (the Settings page shows the file count and "indexing").
    Timer {
        id: retry
        interval: 3000
        repeat: true
        running: daemon.wanted
        onTriggered: {
            if (!daemon.connected) { socket.connected = false; socket.connected = true; }
            else daemon.refreshStatus();
        }
    }
}
