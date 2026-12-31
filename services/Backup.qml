// Back up and restore (Settings > About > Back up and restore): writes the settings and your own themes to one file, and
// brings such a file back without restarting the shell. What goes in, and what may come out, is decided in utils/Backup.js.
//
// A restore first saves the present settings as a backup in ~/.local/state/wernixshell/before-restore.json, for "Undo the
// restore", along with the old values of exactly what it changes. Then come the new themes, and last all settings in one
// write: if a step fails, the settings and the themes are put back as they were.
pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import qs.config
import "../utils/Backup.js" as Format

Singleton {
    id: root

    property bool busy: false
    property string savedPath: ""             // the backup that was just saved
    property string error: ""                 // why the last save or restore did not happen
    property string errorOf: ""               // "save" | "restore"
    // The file that was picked and is waiting for a yes: { name, date, shellVersion, themes: [names], layout, theme, count, warnings, ignored }
    property var preview: null
    property var picked: null                 // its checked contents
    property var undoInfo: null               // { date }: the restore that can be undone
    property string message: ""               // how the last job ended, for scripts
    readonly property string undoFile: Paths.state + "/before-restore.json"
    property string shellVersion: ""

    // ---------- small helpers ----------
    // The whole text of a small file, now. "" when there is none. Not for bindings: they would follow the next file it reads.
    FileView { id: now; preload: false; blockLoading: true; printErrors: false }
    function disk(path) {
        now.path = "";
        now.path = path;
        return now.text();
    }
    // Writes at once and looks whether it arrived, so a full disk is noticed before anything else changes.
    FileView { id: sure; preload: false; blockWrites: true; printErrors: false }
    function writeSure(path, text) { sure.path = path; sure.setText(text); return disk(path) === text; }

    function fail(what, text) {
        if (what === "restore") cancel();
        error = text; errorOf = what; message = text;
        Toasts.show("error", what === "save" ? "No backup was saved" : "Nothing was changed", text, "warning");
        return text;
    }
    function done(icon, title, text) { error = ""; message = title; Toasts.show(icon, title, text); return ""; }
    // Why nothing can be saved or restored right now, or "".
    function blocked() {
        if (busy) return "One moment, the last one is still being worked on.";
        if (!Settings.ready) return "The settings are not loaded yet.";
        if (Settings.broken) return "shell.json has a mistake in it. Correct it first, or put shell.json.backup in its place.";
        if (Themes.customBroken) return "The list of your own themes (themes/index.json) has a mistake in it. Correct it first.";
        return "";
    }

    // The settings in use, with the defaults filled in: { group: { key: value } }.
    function current() {
        const out = {};
        for (const g in Format.RULES) {
            out[g] = {};
            for (const k in Format.RULES[g]) out[g][k] = Settings.defaults[g][k] === undefined ? Settings[g][k] : Settings.get(g, k);
        }
        return out;
    }
    function ownThemes() {
        return Themes.custom.map(t => {
            if (!/^custom:[a-z0-9-]+$/.test(t.id)) return null;
            try { const j = JSON.parse(disk(Themes.customFile(t.id.slice(7)))); return Format.theme({ id: t.id, label: t.label, mode: j.mode, colours: j.colours }); }
            catch (e) { return null; }
        }).filter(t => t);
    }
    function make() { return Format.build(current(), ownThemes(), shellVersion, new Date()); }
    function textOf(backup) { return JSON.stringify(backup, null, 2) + "\n"; }

    // ---------- saving ----------
    // `path` is a file, a folder, or "" for the Documents folder (your home if there is none). A file is never overwritten.
    function save(path) {
        const why = blocked();
        if (why !== "") return fail("save", why);
        const full = path.replace(/^~(?=\/|$)/, Paths.home);
        if (full !== "" && !full.startsWith("/")) return fail("save", "Give the full path, starting with / or ~.");
        savedPath = "";
        place.command = ["sh", "-c", placeScript, "sh", full, Format.suggestedName(new Date())];
        busy = true;
        place.running = true;
        return "";
    }
    readonly property string placeScript: 'f=$1; if [ -z "$f" ]; then f=$(xdg-user-dir DOCUMENTS 2>/dev/null); [ "${f%/}" != "${HOME%/}" ] && [ -d "$f" ] && [ -w "$f" ] || f=$HOME/Documents; '
        + '[ -d "$f" ] && [ -w "$f" ] || f=$HOME; fi\n'
        + 'if [ -d "$f" ]; then d=${f%/}; f=$d/$2; n=1; while [ -e "$f" ] || [ -L "$f" ]; do n=$((n + 1)); f="$d/${2%.json} ($n).json"; done; '
        + 'elif [ -e "$f" ] || [ -L "$f" ]; then exit 2; elif ! [ -d "$(dirname "$f")" ]; then exit 3; fi; printf %s "$f"'
    Process {
        id: place
        stdout: StdioCollector { id: placed }
        onExited: code => {
            if (code !== 0 || placed.text === "") { root.busy = false; root.fail("save", code === 2 ? "There is already a file with that name." : code === 3 ? "That folder does not exist." : "No place for the file was found."); return; }
            writer.path = placed.text;
            writer.setText(root.textOf(root.make()));
        }
    }
    FileView {
        id: writer
        preload: false; printErrors: false
        onSaved: { root.busy = false; root.savedPath = placed.text; root.done("check_circle", "Backup saved", root.shorten(root.savedPath)); }
        onSaveFailed: { root.busy = false; root.fail("save", "The file could not be written. Is the disk full, or the folder read-only?"); }
    }
    function shorten(path) { return path.startsWith(Paths.home + "/") ? "~" + path.slice(Paths.home.length) : path; }

    // ---------- looking into a file ----------
    // With `apply` it is restored straight away (for scripts); otherwise `preview` is filled and restore() does the rest.
    property bool applyAfter: false
    function check(path, apply) {
        const why = blocked();
        if (why !== "") return fail("restore", why);
        const full = path.replace(/^~(?=\/|$)/, Paths.home);
        if (!full.startsWith("/")) return fail("restore", "Give the full path, starting with / or ~.");
        cancel();
        error = "";
        applyAfter = apply;
        reader.file = full;
        reader.command = ["sh", "-c", '[ -e "$1" ] || exit 2; [ -f "$1" ] || exit 3; [ "$(stat -Lc %s "$1")" -le "$2" ] || exit 4; exec head -c "$2" "$1"', "sh", full, String(Format.LIMIT)];
        busy = true;
        reader.running = true;
        return "";
    }
    Process {
        id: reader
        property string file: ""
        stdout: StdioCollector { id: contents }
        onExited: code => {
            root.busy = false;
            if (code !== 0) { root.fail("restore", ({ 2: "There is no such file.", 3: "That is not a file.", 4: "This file is too big to be a backup." })[code] ?? "The file could not be read."); return; }
            const r = Format.parse(contents.text);
            if (!r.ok) { root.fail("restore", r.error); return; }
            root.picked = r.file;
            if (root.applyAfter) root.restore();
            else root.describe();
        }
    }
    function cancel() { picked = null; preview = null; }
    // What a restore would do: { set: the settings that change, add: the new themes }.
    function outlook(file) {
        const plan = Format.plan(file.themes, ownThemes()), map = Object.assign({}, plan.map);
        plan.add.forEach((t, i) => map[t.id] = map[t.id] ?? "custom:new" + i);
        return { set: Format.changes(file, current(), map, Themes.builtin), add: plan.add };
    }
    function describe() {
        const f = picked, { set, add } = outlook(f), theme = f.settings.theme?.name ?? "", own = f.themes.find(t => t.id === theme);
        preview = { name: reader.file.slice(reader.file.lastIndexOf("/") + 1).replace(/[<>\u0000-\u001f]/g, ""), date: f.date, shellVersion: f.shellVersion, themes: f.themes.map(t => t.label), ignored: f.ignored,
                    layout: f.settings.shell?.layout ?? "", theme: theme === "dynamic" ? "Dynamic" : own?.label ?? Themes.find(theme)?.label ?? "",
                    count: Format.count(set), added: add.length, warnings: Format.warnings(current(), set) };
    }

    // ---------- restoring ----------
    // Writes settings, then calls then(ok) once shell.json is saved, or could not be.
    property var after: null
    function store(set, then) {
        if (Format.count(set) === 0) return then(true);
        after = then;
        busy = true;
        giveUp.restart();
        Settings.store(set);
        Settings.lastChange = null;                   // a single step of undo from before would now undo something else
    }
    function stored(ok) {
        if (!after) return;
        const then = after;
        after = null; busy = false;
        giveUp.stop();
        then(ok);
    }
    Connections { target: Settings; function onWritten(ok) { root.stored(ok); } }
    Timer { id: giveUp; interval: 5000; onTriggered: root.stored(false) }
    // How the settings in `set` are in shell.json now; null for one that is not in it.
    function rawOf(set) {
        const out = {};
        for (const g in set) { out[g] = {}; for (const k in set[g]) out[g][k] = Settings.data[g]?.[k] ?? null; }
        return out;
    }
    function fromRaw(raw) {                           // an undefined value is left out of shell.json
        const out = {};
        for (const g in raw) { out[g] = {}; for (const k in raw[g]) out[g][k] = raw[g][k] ?? undefined; }
        return out;
    }

    // Adds the file's themes that are not here. { added, map (id in the file -> id here) }, or null when they could not be written.
    function addThemes(file) {
        const plan = Format.plan(file.themes, ownThemes()), map = Object.assign({}, plan.map), added = [];
        let fine = true;
        for (const t of plan.add) {
            const id = Themes.createCustom(t.label, t.mode, t.colours);
            added.push(Object.assign({}, t, { id }));
            map[t.id] = map[t.id] ?? id;
            try { fine = Format.sameTheme(JSON.parse(disk(Themes.customFile(id.slice(7)))), t); } catch (e) { fine = false; }
            if (!fine) break;
        }
        if (fine && added.length) { try { fine = JSON.parse(disk(Themes.customDir + "/index.json")).length === Themes.custom.length; } catch (e) { fine = false; } }
        if (!fine) { added.forEach(t => Themes.deleteCustom(t.id)); return null; }
        return { added, map };
    }
    function restore() {
        const file = picked, why = blocked();
        if (!file) return "";
        if (why !== "") return fail("restore", why);
        const look = outlook(file);
        if (Format.count(look.set) + look.add.length === 0) {       // and the undo of the restore before this one stays
            cancel();
            return done("check_circle", "Nothing to change", "Everything in this backup is already so.");
        }
        const undoBefore = disk(undoFile), before = make();
        const failed = text => { writeSure(undoFile, undoBefore || "{}\n"); return fail("restore", text); };
        before.undo = { themes: [], before: rawOf(look.set) };
        if (!writeSure(undoFile, textOf(before))) return failed("The present settings could not be saved first. Is the disk full?");
        const themes = addThemes(file);
        if (!themes) return failed("The themes could not be written. Is the disk full?");
        const set = Format.changes(file, current(), themes.map, Themes.builtin), raw = rawOf(set);
        before.undo = { themes: themes.added, before: raw };
        writeSure(undoFile, textOf(before));
        store(set, ok => {
            if (!ok) {
                Settings.store(fromRaw(raw));
                themes.added.forEach(t => Themes.deleteCustom(t.id));
                return failed("shell.json could not be written. Is it read-only, or the disk full?");
            }
            undoInfo = { date: before.date };
            cancel();
            done("download_done", "Backup restored", "Settings > About has an undo.");
        });
        return "";
    }
    // Takes back what the restore changed. The themes it added go, except the ones you changed since or use now.
    function undo() {
        const why = blocked();
        if (why !== "") return fail("restore", why);
        const u = Format.undoable(disk(undoFile));
        if (!u) { forget(); return fail("restore", "There is no restore to undo."); }
        const set = fromRaw(u.before), theme = set.theme, id = theme?.name ?? "";
        if (id.startsWith("custom:") && !Themes.find(id)) {         // you deleted that theme since
            const old = u.file.themes.find(t => t.id === id);
            if (old) theme.name = Themes.createCustom(old.label, old.mode, old.colours);
            else for (const k of ["name", "flavour", "mode"]) delete theme[k];
        }
        store(set, ok => {
            if (!ok) return fail("restore", "shell.json could not be written. Is it read-only, or the disk full?");
            const own = ownThemes();
            for (const t of u.themes)
                if (t.id !== Settings.theme.name && own.some(o => o.id === t.id && o.label === t.label && Format.sameTheme(o, t))) Themes.deleteCustom(t.id);
            forget();
            cancel();
            done("check_circle", "Restore undone", "What it changed is back as it was.");
        });
        return "";
    }
    function forget() { undoInfo = null; writeSure(undoFile, "{}\n"); }      // (writing nothing at all is skipped by FileView)
    Component.onCompleted: {
        shellVersion = disk(Quickshell.shellPath("VERSION")).trim();
        const u = Format.undoable(disk(undoFile));
        if (u) undoInfo = { date: u.file.date };
    }

    // qs -c wernixshell ipc call backup save ""                 # in Documents; or a file, or a folder
    // qs -c wernixshell ipc call backup restore ~/setup.json    # without asking; also: undo, state (how the last one ended)
    IpcHandler {
        target: "backup"
        function save(path: string): string { return root.save(path); }
        function restore(path: string): string { return root.check(path, true); }
        function undo(): string { return root.undo(); }
        function state(): string { return root.busy ? "busy" : root.message; }
    }
}
