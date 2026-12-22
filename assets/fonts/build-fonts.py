#!/usr/bin/env python3
"""Makes the small font files Wernix Shell bundles from the full fonts, so the shell needs no font packages.
Needs: pip install fonttools brotli, and the source fonts below (Arch: ttf-material-symbols-variable,
ttf-jetbrains-mono-nerd, ttf-rubik-vf, ttf-cascadia-code-nerd, ttf-hack, noto-fonts, adwaita-fonts). Run from the repository root:
    python3 assets/fonts/build-fonts.py
Text fonts keep Latin, Greek, Cyrillic, punctuation, arrows, maths, box drawing and the Powerline symbols, as woff2.
Material Symbols keeps only the icons the QML actually uses (their names are found by searching the source files)."""
import re, sys
from pathlib import Path
from fontTools.ttLib import TTFont
from fontTools import subset
from fontTools.varLib import instancer

OUT = Path("assets/fonts")
SYS = Path("/usr/share/fonts/TTF")
TEXT_RANGES = "U+0020-024F,U+0300-036F,U+0370-03FF,U+0400-04FF,U+1E00-1EFF,U+2000-206F,U+2070-209F,U+20A0-20CF,U+2100-214F,U+2190-21FF,U+2200-22FF,U+2300-23FF,U+2500-25FF,U+2600-26FF,U+2700-27BF,U+E0A0-E0D7"

def save(font, name):
    font.flavor = "woff2"
    font.save(OUT / name)
    print(f"{name}: {(OUT / name).stat().st_size // 1024} KB")

def subset_text(src, name, instance=None):
    if (OUT / name).exists(): return            # already built; delete the file to rebuild it
    f = TTFont(src)
    if instance: f = instancer.instantiateVariableFont(f, instance)
    opts = subset.Options(); opts.layout_features = ["*"]; opts.name_IDs = ["*"]; opts.notdef_outline = True; opts.glyph_names = False
    opts.retain_gids = True                  # keep every glyph number: a system copy of the same family can then never be mixed up with this one
    s = subset.Subsetter(opts); s.populate(unicodes=subset.parse_unicodes(TEXT_RANGES)); s.subset(f)
    save(f, name)

for w in ["Light", "Regular", "Medium", "SemiBold", "Bold", "Italic"]:
    subset_text(SYS / f"JetBrainsMonoNerdFont-{w}.ttf", f"jetbrains-mono-nerd-{w.lower()}.woff2")
for w in ["Light", "Regular", "SemiBold", "Bold"]:
    subset_text(SYS / f"CaskaydiaCoveNerdFont-{w}.ttf", f"caskaydia-cove-nerd-{w.lower()}.woff2")
subset_text(SYS / "Rubik%5Bwght%5D.ttf", "rubik-variable.woff2")
for w in ["Regular", "Bold", "Italic"]:
    subset_text(SYS / f"Hack-{w}.ttf", f"hack-{w.lower()}.woff2")
for w in ["Regular", "Medium", "Bold"]:
    subset_text(Path("/usr/share/fonts/noto") / f"NotoSans-{w}.ttf", f"noto-sans-{w.lower()}.woff2")
subset_text(Path("/usr/share/fonts/Adwaita/AdwaitaSans-Regular.ttf"), "adwaita-sans-variable.woff2")

# Material Symbols (Outlined, Rounded, Sharp): pin the axes to the default look, then keep only the icons used.
used = set()
for p in Path(".").rglob("*"):
    if p.suffix in (".qml", ".js") and ".git" not in p.parts:
        used |= set(re.findall(r"[a-z][a-z0-9_]+", p.read_text(errors="ignore")))
for style in ["Outlined", "Rounded", "Sharp"]:
    if (OUT / f"material-symbols-{style.lower()}.woff2").exists(): continue
    f = instancer.instantiateVariableFont(TTFont(SYS / f"MaterialSymbols{style}[FILL,GRAD,opsz,wght].ttf"), {"FILL": 0, "GRAD": 0, "opsz": 24, "wght": 400})
    cmap = f.getBestCmap(); rev = {g: chr(c) for c, g in cmap.items()}
    lig = {}                                           # icon name -> ligature glyph
    for lookup in f["GSUB"].table.LookupList.Lookup:
        for st in lookup.SubTable:
            st = getattr(st, "ExtSubTable", st)
            for first, ligs in getattr(st, "ligatures", {}).items():
                for l in ligs:
                    lig["".join(rev.get(g, "?") for g in [first] + l.Component)] = l.LigGlyph
    want = sorted(n for n in lig if n in used)
    chars = sorted({c for n in want for c in n})
    opts = subset.Options(); opts.layout_features = ["*"]; opts.name_IDs = ["*"]; opts.layout_closure = False; opts.notdef_outline = True; opts.retain_gids = True   # same glyph numbers as an installed copy
    s = subset.Subsetter(opts); s.populate(unicodes=[ord(c) for c in chars], glyphs=[lig[n] for n in want]); s.subset(f)
    save(f, f"material-symbols-{style.lower()}.woff2")
    print(f"{style}: {len(want)} icons kept")
