// The calculator behind Quick: everything utils/Calc.js does, plus "20% of 150", a few functions (sqrt, sin, round...) and
// the constants pi and e. Words are checked against a fixed list BEFORE anything is evaluated, so arbitrary JS can never run.
// Returns the result as a string, or null when the text is not a calculation.
.pragma library

const functions = ["sqrt", "cbrt", "abs", "round", "floor", "ceil", "sin", "cos", "tan", "asin", "acos", "atan", "log", "ln", "exp"];
const constants = { pi: "Math.PI", e: "Math.E" };

function format(v) { return typeof v === "number" && isFinite(v) ? String(+v.toPrecision(12)) : null; }

function evaluate(input) {
    const text = input.trim().toLowerCase().replace(/×/g, "*").replace(/÷/g, "/")
        // "1,000" and "1,234,567.5" are thousands; any other comma is a decimal one ("2,5").
        .replace(/[\d.,]+/g, n => /^[1-9]\d{0,2}(,\d{3})+(\.\d+)?$/.test(n) ? n.replace(/,/g, "") : n.replace(/,/g, "."));
    if (text === "") return null;
    const of = text.match(/^(\d+(?:\.\d+)?)\s*%\s*of\s*(-?\d+(?:\.\d+)?)$/);       // "20% of 150"
    if (of) return format(parseFloat(of[1]) / 100 * parseFloat(of[2]));
    if (!/^[0-9a-z+\-*/%^().\s]+$/.test(text)) return null;
    const words = text.match(/[a-z]+/g) ?? [];
    if (words.some(w => !functions.includes(w) && !(w in constants))) return null;
    // Needs an operator or a function: a plain number, or the letter "e" on its own, is not a calculation.
    if (!words.some(w => functions.includes(w)) && !/[+\-*/%^]/.test(text.replace(/^\s*-/, ""))) return null;
    if (words.some(w => functions.includes(w)) && !/[0-9]/.test(text) && !words.some(w => w in constants)) return null;
    let code = text.replace(/\^/g, "**").replace(/[a-z]+/g, w => w in constants ? constants[w] : "Math." + (w === "ln" ? "log" : w === "log" ? "log10" : w));
    code = code.replace(/(\d+(?:\.\d+)?)\s*%(?!\s*[\d(])/g, "($1/100)");            // "50%" alone
    try {
        return format(Function('"use strict"; return (' + code + ")")());
    } catch (e) {
        return null;
    }
}
