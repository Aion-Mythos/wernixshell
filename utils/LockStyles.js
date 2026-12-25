// The lists the lock screen and its settings page share: clock styles, positions and so on, as { value, label }.
.pragma library

const CLOCK_STYLES = [
    { value: "hexagons", label: "Hexagons" },
    { value: "dial", label: "Hexagon dial" },
    { value: "digital", label: "Digital" },
    { value: "stacked", label: "Stacked digital" },
    { value: "analogMinimal", label: "Analog, minimal" },
    { value: "analogClassic", label: "Analog, classic" },
    { value: "analogNumbered", label: "Analog, numbered" },
    { value: "wordEn", label: "Words, English" },
    { value: "wordUr", label: "Words, Urdu" },
    { value: "posterSolid", label: "Poster, solid" },
    { value: "posterOutline", label: "Poster, outlined" },
    { value: "posterSerif", label: "Poster, serif" }
];
const POSITIONS = [
    { value: "topLeft", label: "Top left" }, { value: "topCentre", label: "Top centre" }, { value: "topRight", label: "Top right" },
    { value: "centre", label: "Centre" },
    { value: "bottomLeft", label: "Bottom left" }, { value: "bottomCentre", label: "Bottom centre" }, { value: "bottomRight", label: "Bottom right" }
];
const COLOUR_ROLES = [
    { value: "onSurface", label: "Text" }, { value: "primary", label: "Primary" }, { value: "secondary", label: "Secondary" },
    { value: "tertiary", label: "Tertiary" }
];

const FONTS = ["auto", "Rubik", "Space Grotesk", "Montserrat", "Outfit", "Instrument Serif", "DM Serif Display", "Fraunces", "Syncopate",
    "Michroma", "Zen Dots", "Jura", "Orbitron", "Unbounded", "Big Shoulders Display"].map(f => ({ value: f, label: f === "auto" ? "Automatic" : f }));

// Which clock component and which variant a style value means: { file, face, variant, lang }.
function resolve(style) {
    switch (style) {
    case "hexagons": return { file: "HexClock" };
    case "dial": return { file: "HexDial" };
    case "stacked": return { file: "StackedClock" };
    case "analogMinimal": return { file: "AnalogClock", face: "minimal" };
    case "analogClassic": return { file: "AnalogClock", face: "classic" };
    case "analogNumbered": return { file: "AnalogClock", face: "numbered" };
    case "wordEn": return { file: "WordClock", lang: "en" };
    case "wordUr": return { file: "WordClock", lang: "ur" };
    case "posterSolid": return { file: "PosterClock", variant: "solid" };
    case "posterOutline": return { file: "PosterClock", variant: "outline" };
    case "posterSerif": return { file: "PosterClock", variant: "serif" };
    default: return { file: "DigitalClock" };
    }
}

// Where the middle of the clock sits, as fractions of the screen: [x, y].
function anchorFor(position) {
    const x = position.endsWith("Left") ? 0.22 : position.endsWith("Right") ? 0.78 : 0.5;
    const y = position.startsWith("top") ? 0.26 : position.startsWith("bottom") ? 0.68 : 0.40;
    return [x, y];
}
