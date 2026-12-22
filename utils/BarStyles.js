.pragma library
// The six bar styles, in the order the pickers show them. Drawn by modules/bar.
const list = [
    { value: "islands", label: "Islands" },         // three groups joined to the screen edge
    { value: "pill", label: "Pill" },               // one long capsule
    { value: "floating", label: "Floating" },       // a slab with soft corners, set in from the edges
    { value: "straight", label: "Straight" },       // edge to edge
    { value: "dock", label: "Dock" },               // everything in one centred capsule
    { value: "notch", label: "Notch" }              // the dock, joined to the screen edge
];
// Styles from older versions, and the one that replaces each.
const replaced = { glass: "pill", outline: "pill", neon: "pill", tabs: "islands", transparent: "islands", fade: "straight", line: "straight" };
function current(value) { return list.some(s => s.value === value) ? value : replaced[value] ?? "islands"; }
