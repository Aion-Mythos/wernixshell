.pragma library
// Reads what wrx prints, for the Packages window.

// A package name pacman accepts; a leading "-" would be read as an option.
const NAME = /^[A-Za-z0-9@_+][A-Za-z0-9@._+-]*$/;

// `wrx search` (yay -Ss): "repo/name version (...) [installed]", then an indented description.
function packages(text, term) {
    const list = [];
    let last = null;
    for (const line of text.replace(/\x1b\[[0-9;]*m/g, "").split("\n")) {
        const head = line.match(/^([a-z0-9-]+)\/(\S+)\s+(\S+)(.*)$/);
        if (head) {
            last = NAME.test(head[2]) ? { repo: head[1], name: head[2], version: head[3], installed: /[[(]installed/i.test(head[4]), about: "" } : null;
            if (last) list.push(last);
        } else if (last && /^\s+\S/.test(line)) {
            last.about = (last.about + " " + line.trim()).trim();
        }
    }
    const exact = p => p.name === term.trim() ? 0 : 1;
    return list.sort((a, b) => exact(a) - exact(b));
}

// The same rule as wrx/src/snap.rs.
function validName(name) {
    return /^[A-Za-z0-9_][A-Za-z0-9._-]{0,63}$/.test(name);
}

function snapshots(text) {
    return text.split("\n").map(l => l.trim()).filter(validName);
}
