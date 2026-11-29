// Evaluates a plain maths expression. Only digits, + - * / % ^ ( ) . and spaces are allowed,
// checked with a regex BEFORE evaluating, so arbitrary JS can never run.
// Returns a string result, or null if the input isn't a (valid) calculation.
.pragma library

function evaluate(input) {
    if (!/^[0-9+\-*/%^().\s]+$/.test(input)) return null;
    if (!/[+\-*/%^]/.test(input.replace(/^\s*-/, ""))) return null;   // needs an operator
    try {
        const v = Function('"use strict"; return (' + input.replace(/\^/g, "**") + ")")();
        return typeof v === "number" && isFinite(v) ? String(+v.toPrecision(12)) : null;
    } catch (e) {
        return null;   // e.g. unbalanced brackets
    }
}
