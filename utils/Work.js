.pragma library
// Reads the output of the programs behind the Work tab (services/Work.qml).

// "code, ~/Projects, /srv/git" as full paths; a plain name is a folder in your home.
function folders(setting, home) {
    return [...new Set(setting.split(",").map(f => f.trim().replace(/\/+$/, "")).filter(f => f)
        .map(f => f.startsWith("/") ? f : home + "/" + f.replace(/^~\/?/, "")))];
}

// The lines of utils/projects.sh as { path, name, branch, changed, ahead }: the ones with work left (something to commit or
// push) first, then by name.
function projects(text) {
    return text.split("\n").map(l => l.split("\t")).filter(p => p.length === 4)
        .map(p => ({ path: p[0], name: p[0].split("/").pop(), branch: p[1], changed: +p[2], ahead: +p[3] }))
        .sort((a, b) => left(b) - left(a) || a.name.localeCompare(b.name));
}
function left(p) { return p.changed > 0 || p.ahead > 0; }
// The projects whose name or branch contains the typed text.
function matching(list, query) {
    const q = query.trim().toLowerCase();
    return list.filter(p => p.name.toLowerCase().includes(q) || p.branch.toLowerCase().includes(q));
}
function status(p) {
    return [p.changed && p.changed + " changed", p.ahead && p.ahead + " to push"].filter(s => s).join(", ") || "No changes";
}

// `ss -tlnpH` as { port, name }, lowest port first. Only your own programs have a name there, so others are left out.
function servers(text) {
    const byPort = {};
    for (const line of text.split("\n")) {
        const port = line.trim().split(/\s+/)[3]?.split(":").pop(), name = line.match(/users:\(\("([^"]+)"/)?.[1];
        if (port && name) byPort[port] = name;
    }
    return Object.keys(byPort).map(p => ({ port: +p, name: byPort[p] })).sort((a, b) => a.port - b.port);
}

// The core count, then `top -b -n 2`: the busiest programs as { name, cpu, memory } (0..1 of the whole computer), all processes
// of one program added up. Only the last round counts, as the first is an average since the start.
// `pids` are its processes that belong to `user` (top may cut the name: "someone+"), empty for programs of others and for
// those the desktop itself runs on, which must not be ended from here.
const VITAL = ["qs", "quickshell", ".quickshell-wra", "wernixd", "Hyprland", "Xwayland", "systemd", "(sd-pam)", "dbus-daemon", "dbus-broker", "dbus-broker-lau", "pipewire", "wireplumber", "start-hyprland", "uwsm"];
function programs(text, most, user) {
    const cores = parseInt(text) || 1, sum = new Map();
    for (const line of text.split("\ntop - ").pop().split("\n")) {
        const p = line.trim().split(/\s+/);
        if (!/^\d+$/.test(p[0]) || p.length < 12) continue;
        const name = p.slice(11).join(" ");
        if (name === "top") continue;
        const s = sum.get(name) ?? { name, cpu: 0, memory: 0, pids: [] };
        s.cpu += p[8] / 100 / cores; s.memory += p[9] / 100;
        if (user && !VITAL.includes(name) && (p[1] === user || (p[1].endsWith("+") && user.startsWith(p[1].slice(0, -1))))) s.pids.push(+p[0]);
        sum.set(name, s);
    }
    return [...sum.values()].sort((a, b) => b.cpu - a.cpu || b.memory - a.memory || a.name.localeCompare(b.name)).slice(0, most);
}
