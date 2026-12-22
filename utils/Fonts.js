// Which bundled font files make up each family, and which families the shell needs right now.
// services/Fonts.qml loads only those files, so the twenty-odd desktop clock typefaces and the fonts you did not
// pick cost nothing until you choose them. A family the shell names but does not bundle (a system font you typed,
// or Anurati) has no files here and is left to the system.
.pragma library

// Family name (as the shell asks for it in font.family) -> files in assets/fonts, without ".woff2".
const files = {
    // The shell's default and menu fonts (subsets: see assets/fonts/build-fonts.py).
    "Adwaita Sans": ["adwaita-sans-variable"],
    "CaskaydiaCove Nerd Font": ["caskaydia-cove-nerd-regular", "caskaydia-cove-nerd-light", "caskaydia-cove-nerd-semibold", "caskaydia-cove-nerd-bold"],
    "Hack": ["hack-regular", "hack-italic", "hack-bold"],
    "JetBrainsMono Nerd Font": ["jetbrains-mono-nerd-regular", "jetbrains-mono-nerd-italic", "jetbrains-mono-nerd-light", "jetbrains-mono-nerd-medium", "jetbrains-mono-nerd-semibold", "jetbrains-mono-nerd-bold"],
    "Material Symbols Outlined": ["material-symbols-outlined"],
    "Material Symbols Rounded": ["material-symbols-rounded"],
    "Material Symbols Sharp": ["material-symbols-sharp"],
    "Noto Sans": ["noto-sans-regular", "noto-sans-medium", "noto-sans-bold"],
    "Rubik": ["rubik-variable"],
    "IBM Plex Sans": ["ibm-plex-sans-latin-400-normal", "ibm-plex-sans-latin-400-italic", "ibm-plex-sans-latin-500-normal", "ibm-plex-sans-latin-600-normal"],
    // The dashboard typefaces (Settings > Fonts > Dashboard typefaces) and other fonts offered in Settings > Fonts.
    "Space Grotesk": ["space-grotesk-latin-300-normal", "space-grotesk-latin-500-normal"],
    "Instrument Serif": ["instrument-serif-latin-400-normal", "instrument-serif-latin-400-italic"],
    "Fraunces": ["fraunces-latin-400-italic"],
    "Bricolage Grotesque": ["bricolage-grotesque-latin-600-normal"],
    "Unbounded": ["unbounded-latin-500-normal"],
    "Syne": ["syne-latin-600-normal"],
    "Outfit": ["outfit-latin-300-normal"],
    "DM Serif Display": ["dm-serif-display-latin-400-normal"],
    "Space Mono": ["space-mono-latin-400-normal"],
    "IBM Plex Mono": ["ibm-plex-mono-latin-400-normal"],
    // The desktop clock and lock screen (Settings > Wallpaper & style > Clock font).
    "Syncopate": ["syncopate-latin-400-normal", "syncopate-latin-700-normal"],
    "Montserrat": ["montserrat-latin-400-normal", "montserrat-latin-500-normal"],
    "Zen Dots": ["zen-dots-latin-400-normal"],
    "Michroma": ["michroma-latin-400-normal"],
    "Jura": ["jura-latin-400-normal"],
    "Orbitron": ["orbitron-latin-400-normal", "orbitron-latin-900-normal"],
    "Audiowide": ["audiowide-latin-400-normal"],
    "Krona One": ["krona-one-latin-400-normal"],
    "Oxanium": ["oxanium-latin-700-normal"],
    "Exo 2": ["exo-2-latin-700-normal"],
    "Rajdhani": ["rajdhani-latin-600-normal"],
    "Lexend Zetta": ["lexend-zetta-latin-500-normal"],
    "Bruno Ace": ["bruno-ace-latin-400-normal"],
    "Aldrich": ["aldrich-latin-400-normal"],
    "Anta": ["anta-latin-400-normal"],
    "Gruppo": ["gruppo-latin-400-normal"],
    "Train One": ["train-one-latin-400-normal"],
    "DotGothic16": ["dotgothic16-latin-400-normal"],
    "Dela Gothic One": ["dela-gothic-one-latin-400-normal"],
    "Big Shoulders Display": ["big-shoulders-display-latin-800-normal"]
};

// The families the desktop clock draws with. `t` holds the Theme's family names (poster, sub, tech, dots, clock,
// heading, script); this mirrors the styles in modules/wallpaper/DesktopClock.qml.
function clockFamilies(style, clockFont, t) {
    if (clockFont && clockFont !== "auto") return [clockFont];      // one chosen typeface for every line
    if (style === "greeting") return [t.tech, t.dots];
    if (style === "big") return [t.clock, t.heading, t.script];
    if (style === "stacked" || style === "minimal") return [t.clock, t.script];
    return [t.poster, t.sub];                                       // "poster", the default
}

// File names for a list of families, each once, in order. Families with no bundled files are skipped.
function filesFor(families) {
    const out = [];
    for (const f of families)
        for (const file of (Object.prototype.hasOwnProperty.call(files, f) ? files[f] : []))   // not "toString" & co.
            if (out.indexOf(file) < 0) out.push(file);
    return out;
}
