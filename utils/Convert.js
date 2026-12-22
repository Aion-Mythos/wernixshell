// Unit conversion for Quick: "5 km in mi", "70f to c", "2.5 h to min". Pure maths, no network (so no currencies).
// convert(text) returns { from, to, value, text } or null when the text is not a conversion between two units of one kind.
.pragma library

// Each unit: its kind and how many base units it is (metres, grams, litres, seconds, bytes, m/s, square metres, radians).
// Temperature is separate (it is not a plain factor).
const table = {
    length: { base: "m", units: {
        mm: [0.001, "millimetre millimetres millimeter millimeters"], cm: [0.01, "centimetre centimetres centimeter centimeters"],
        m: [1, "metre metres meter meters"], km: [1000, "kilometre kilometres kilometer kilometers"],
        in: [0.0254, "inch inches \""], ft: [0.3048, "foot feet '"], yd: [0.9144, "yard yards"], mi: [1609.344, "mile miles"],
        nmi: [1852, "nauticalmile nauticalmiles"] } },
    mass: { base: "g", units: {
        mg: [0.001, "milligram milligrams"], g: [1, "gram grams"], kg: [1000, "kilogram kilograms kilo kilos"], t: [1e6, "tonne tonnes ton"],
        oz: [28.349523125, "ounce ounces"], lb: [453.59237, "pound pounds lbs"], st: [6350.29318, "stone stones"] } },
    volume: { base: "l", units: {
        ml: [0.001, "millilitre millilitres milliliter milliliters"], l: [1, "litre litres liter liters"],
        tsp: [0.00492892, "teaspoon teaspoons"], tbsp: [0.0147868, "tablespoon tablespoons"], floz: [0.0295735, "fluidounce fluidounces"],
        cup: [0.236588, "cups"], pt: [0.473176, "pint pints"], qt: [0.946353, "quart quarts"], gal: [3.78541, "gallon gallons"] } },
    time: { base: "s", units: {
        ms: [0.001, "millisecond milliseconds"], s: [1, "sec secs second seconds"], min: [60, "mins minute minutes"],
        h: [3600, "hr hrs hour hours"], d: [86400, "day days"], wk: [604800, "week weeks"], yr: [31557600, "year years"] } },
    data: { base: "b", units: {
        bit: [0.125, "bits"], b: [1, "byte bytes"], kb: [1000, "kilobyte kilobytes"], mb: [1e6, "megabyte megabytes"], gb: [1e9, "gigabyte gigabytes"],
        tb: [1e12, "terabyte terabytes"], kib: [1024, "kibibyte kibibytes"], mib: [1048576, "mebibyte mebibytes"],
        gib: [1073741824, "gibibyte gibibytes"], tib: [1099511627776, "tebibyte tebibytes"] } },
    speed: { base: "m/s", units: {
        "m/s": [1, "mps"], "km/h": [1 / 3.6, "kmh kph kmph"], mph: [0.44704, "mi/h"], kn: [0.514444, "kt knot knots"] } },
    area: { base: "m2", units: {
        mm2: [1e-6, ""], cm2: [1e-4, ""], m2: [1, "sqm"], km2: [1e6, "sqkm"], ha: [1e4, "hectare hectares"],
        ft2: [0.09290304, "sqft"], acre: [4046.8564224, "acres"] } },
    angle: { base: "rad", units: { rad: [1, "radian radians"], deg: [Math.PI / 180, "degree degrees °"] } }
};

const temps = { c: "c celsius °c", f: "f fahrenheit °f", k: "k kelvin" };

// name (as typed, lower case) -> { kind, key, factor }
const lookup = (() => {
    const map = {};
    for (const kind in table)
        for (const key in table[kind].units) {
            const [factor, aliases] = table[kind].units[key];
            map[key] = { kind, key, factor };
            for (const a of aliases.split(" ").filter(x => x !== "")) map[a] = { kind, key, factor };
        }
    for (const key in temps) for (const a of temps[key].split(" ")) map[a] = { kind: "temperature", key, factor: 1 };
    // Names typed with a space ("fl oz", "nautical miles") are matched after the spaces are removed.
    return map;
})();

function toCelsius(v, k) { return k === "c" ? v : k === "f" ? (v - 32) * 5 / 9 : v - 273.15; }
function fromCelsius(v, k) { return k === "c" ? v : k === "f" ? v * 9 / 5 + 32 : v + 273.15; }

function pretty(n) {
    if (!isFinite(n)) return "";
    if (n !== 0 && (Math.abs(n) >= 1e12 || Math.abs(n) < 1e-4)) return n.toExponential(4).replace(/\.?0+e/, "e");
    return String(+n.toPrecision(7));
}

function convert(input) {
    const m = input.trim().toLowerCase().match(/^(-?\d+(?:[.,]\d+)?)\s*([a-z°"'/0-9 ]+?)\s+(?:to|in|into|as|->|=>)\s+([a-z°"'/0-9 ]+)$/)
           || input.trim().toLowerCase().match(/^(-?\d+(?:[.,]\d+)?)\s*([a-z°"'/0-9]+?)\s*(?:->|=>)\s*([a-z°"'/0-9]+)$/);
    if (!m) return null;
    const n = parseFloat(m[1].replace(",", "."));
    const a = lookup[m[2].replace(/\s+/g, "")], b = lookup[m[3].replace(/\s+/g, "")];
    if (!a || !b || a.kind !== b.kind) return null;
    let out;
    if (a.kind === "temperature") out = fromCelsius(toCelsius(n, a.key), b.key);
    else out = n * a.factor / b.factor;
    const unit = k => k === "c" || k === "f" ? "°" + k.toUpperCase() : k === "k" && a.kind === "temperature" ? "K" : k;
    return { from: pretty(n) + " " + unit(a.key), to: unit(b.key), value: out, text: pretty(out) + " " + unit(b.key) };
}
