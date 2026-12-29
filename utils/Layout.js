// The two layouts of the shell and what differs between them. "ricer" is the rail shell, "beginner" the taskbar one.
.pragma library

var list = [
    { value: "ricer", label: "Ricer's Dream", note: "The rail on the side, a drawer for panels, everything to customise." },
    { value: "beginner", label: "Beginner Friendly", note: "A taskbar at the bottom with a Start menu, and simpler settings." }
];

function current(value) { return value === "beginner" ? "beginner" : "ricer"; }

// What the Start menu lists of a search: everything but the session actions, which the launcher makes you hold.
function startResults(results) { return results.filter(r => r.kind !== "action"); }
