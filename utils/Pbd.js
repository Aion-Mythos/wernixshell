.pragma library
// Reading pbd's D-Bus properties and editing /etc/pbd/pbd.toml (only the keys the Settings page offers).

// `busctl --json=short get-property` prints one line per property, in the order asked.
function props(text, names) {
    const lines = text.trim().split("\n");
    if (lines.length !== names.length) return null;
    const out = {};
    try { names.forEach((n, i) => out[n] = JSON.parse(lines[i]).data); } catch (e) { return null; }
    return out;
}

function span(lines, table) {
    const start = lines.findIndex(l => l.trim() === "[" + table + "]");
    if (start < 0) return null;
    let end = start + 1;
    while (end < lines.length && !/^\s*\[/.test(lines[end])) end++;
    return { start: start, end: end };
}
function find(lines, s, key) {
    for (let i = s.start + 1; i < s.end; i++)
        if (new RegExp("^\\s*" + key + "\\s*=").test(lines[i])) return i;
    return -1;
}

// The value as written, without quotes or comment; undefined when the file leaves it at the default.
function get(text, table, key) {
    const lines = text.split("\n"), s = span(lines, table), i = s ? find(lines, s, key) : -1;
    return i < 0 ? undefined : lines[i].split("=")[1].split("#")[0].trim().replace(/^["']|["']$/g, "");
}

// `value` as TOML (strings with their quotes); null takes the line out, which means the default.
function set(text, table, key, value) {
    const lines = text.replace(/\n+$/, "").split("\n"), s = span(lines, table), i = s ? find(lines, s, key) : -1;
    const line = key + " = " + value;
    if (i >= 0) value === null ? lines.splice(i, 1) : lines.splice(i, 1, line);
    else if (value !== null) s ? lines.splice(s.start + 1, 0, line) : lines.push("", "[" + table + "]", line);
    return lines.join("\n") + "\n";
}
