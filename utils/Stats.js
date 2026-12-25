.pragma library
// Reads the numbers of /proc and /sys behind services/SystemStats.qml.

// The per-core lines of /proc/stat as [idle, total] each.
function cores(text) {
    return text.split("\n").filter(l => /^cpu\d/.test(l)).map(l => {
        const f = l.trim().split(/\s+/).slice(1).map(Number);
        return [f[3] + (f[4] ?? 0), f.reduce((a, b) => a + b, 0)];
    });
}
// How busy each core was between two such readings, 0..1.
function busy(before, now) {
    return now.map((c, i) => {
        const dt = c[1] - (before[i]?.[1] ?? c[1]);
        return dt > 0 ? Math.max(0, Math.min(1, 1 - (c[0] - before[i][0]) / dt)) : 0;
    });
}
// Bytes read and written since boot, from /proc/diskstats: whole disks only, as partitions and mapped volumes count the same bytes again.
function disks(text) {
    let read = 0, written = 0;
    for (const line of text.split("\n")) {
        const f = line.trim().split(/\s+/);
        if (/^(nvme\d+n\d+|sd[a-z]+|vd[a-z]+|mmcblk\d+)$/.test(f[2] ?? "")) { read += f[5] * 512; written += f[9] * 512; }
    }
    return [read, written];
}
// The average speed of the cores in MHz, from /proc/cpuinfo; 0 if it is not there.
function mhz(text) {
    const all = [...(text.match(/^cpu MHz\s*:\s*[\d.]+/gm) ?? [])].map(l => parseFloat(l.split(":")[1]));
    return all.length ? Math.round(all.reduce((a, b) => a + b, 0) / all.length) : 0;
}
// How much of the memory is in use, 0..1, from /proc/meminfo.
function memoryUsed(text) {
    const kb = name => parseInt(text.match(new RegExp("^" + name + ":\\s+(\\d+)", "m"))?.[1]);
    const used = 1 - kb("MemAvailable") / kb("MemTotal");
    return isNaN(used) ? 0 : used;
}
// Whether to warn now: once when `value` passes `high`, and again only after it was well below that.
function warn(state, value, high) {
    if (value >= high && !state.warned) return state.warned = true;
    if (value < high - 0.05) state.warned = false;
    return false;
}
// `history` with one more reading per name, the last `most` of each.
function push(history, sample, most) {
    const out = {};
    for (const k in sample) out[k] = [...(history[k] ?? []), sample[k]].slice(-most);
    return out;
}
