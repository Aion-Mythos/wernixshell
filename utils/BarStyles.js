.pragma library
// The bar styles, in the order the pickers show them. Drawn by modules/bar.
const list = [
    { value: "rail", label: "Rail", note: "A solid strip in the accent colour, edge to edge." },
    { value: "frame", label: "Frame", note: "The rail, and a thin border in the same colour around the whole screen." },
    { value: "blocks", label: "Blocks", note: "Three cut blocks on the screen edge, with the desktop between them." },
    { value: "blade", label: "Blade", note: "Everything in one cut block in the middle of the edge." },
    { value: "slate", label: "Slate", note: "A dark strip with a line in the accent colour." }
];
// Styles from older versions, and the one that replaces each. Anything else is the rail.
const replaced = { islands: "blocks", tabs: "blocks", transparent: "blocks", dock: "blade", notch: "blade", straight: "slate", fade: "slate", line: "slate" };
function current(value) { return list.some(s => s.value === value) ? value : replaced[value] ?? "rail"; }
