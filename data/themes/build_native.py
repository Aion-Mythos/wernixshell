#!/usr/bin/env python3
"""Builds the seven native Wernix themes (Colour System 7) from docs/design/wernix-colors.css.

    python3 data/themes/build_native.py

The CSS file is the one source of truth. wernix_css.py resolves it the way a browser would (cascade, var(), color-mix), and
this script writes, for every palette:
    data/themes/<id>/dark.json          Wernix Deep (the default dark look)
    data/themes/<id>/dark-tinted.json   the Tinted dark variant (the Easter egg in Theme Center)
    data/themes/<id>/light.json
in the shell's Material-style roles (docs/design/colour-system.md has the mapping), plus docs/design/wernix-tokens.json, the
resolved export of the same CSS for other code (the wallpaper generator reads it through wernix_css.py directly), and it
refreshes the native entries of data/themes/index.json (swatches, `variants`). Nothing is hand-copied: every hex comes from
the CSS. Only the 16 terminal slots (term0..15) blend a status colour toward its light or dark anchor, because a terminal
needs brighter and dimmer variants than the UI's status tokens provide.
"""
import json, re, sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))
from wernix_css import Css, PALETTES

ROOT = HERE.parent.parent
CSS = Css.load()

# theme folder -> palette id in the CSS. "wernixos" keeps its old id (it is the default theme and the base layer).
THEMES = {"wernixos": "wernix", "verdigris": "verdigris", "multani": "multani", "foundry": "foundry",
          "nightshade": "nightshade", "jamun": "jamun", "graphite": "graphite"}
LABELS = {"wernixos": "Wernix", "verdigris": "Verdigris", "multani": "Multani", "foundry": "Foundry",
          "nightshade": "Nightshade", "jamun": "Jamun", "graphite": "Graphite"}
# file name -> (data-theme, data-variant, mode written into the file)
STATES = {"dark": ("dark", None, "dark"), "dark-tinted": ("dark", "tinted", "dark"), "light": ("light", None, "light")}
PRIMITIVE = re.compile(r"^(accent|neutral|success|warning|error|info)-\d+$")


def resolve(pid, state):
    """Every semantic and component token of one palette in one state, as plain hex (or rgba for scrim), plus its primitives."""
    theme, variant, _ = STATES[state]
    all_ = CSS.resolve(palette=pid, theme=theme, variant=variant)
    prim = {k: v for k, v in all_.items() if PRIMITIVE.match(k)}
    out = {k: v for k, v in all_.items() if not PRIMITIVE.match(k) and not k.startswith("night-")}
    out["_prim"] = prim
    return out


def h(x): return x.lstrip("#").lower()
def rgb(x): x = h(x); return [int(x[i:i + 2], 16) for i in (0, 2, 4)]
def mix(a, b, t): return "".join(f"{round(p + (q - p) * t):02x}" for p, q in zip(rgb(a), rgb(b)))


def build(tid, pid, state):
    t = resolve(pid, state)
    mode = STATES[state][2]
    dark = mode == "dark"
    P = resolve(pid, "dark" if dark else "light")["_prim"]       # fixed roles and key colours use the ramps as written (deep), so they are the same in every variant
    other = resolve(pid, "light" if dark else "dark")
    # Elevation ladder. In dark mode raised/overlay/hover often share a value, so the top step falls back to border-default.
    lowest, low = t["surface-sunken"], t["background-default"]
    if dark:
        cont, high = t["surface-default"], t["surface-raised"]
        top = t["surface-overlay"] if t["surface-overlay"] != high else t["border-default"]
        bright = t["surface-hover"] if t["surface-hover"] != top else t["border-default"]
    else:
        lowest, low = t["surface-default"], t["surface-default"]
        cont, high, top, bright = t["background-subtle"], t["background-subtle"], t["border-default"], t["surface-default"]
    onfix = t["error-solid-foreground"]
    c = {
        "background": t["background-default"], "onBackground": t["text-primary"],
        "surface": t["background-default"], "onSurface": t["text-primary"], "onSurfaceVariant": t["text-secondary"],
        "surfaceDim": t["surface-sunken"], "surfaceBright": bright, "surfaceTint": t["accent-default"],
        "surfaceContainerLowest": lowest, "surfaceContainerLow": low, "surfaceContainer": cont,
        "surfaceContainerHigh": high, "surfaceContainerHighest": top, "surfaceVariant": high,
        "outline": t["border-control"], "outlineVariant": t["border-default"],
        "primary": t["accent-default"], "onPrimary": t["accent-foreground"],
        "primaryContainer": t["accent-subtle"], "onPrimaryContainer": t["accent-subtle-foreground"],
        "secondary": t["text-link"], "onSecondary": t["accent-foreground"],
        "secondaryContainer": t["surface-selected"], "onSecondaryContainer": t["text-on-selected"],
        "tertiary": t["text-tertiary"], "onTertiary": t["background-default"],
        "tertiaryContainer": top, "onTertiaryContainer": t["text-primary"],
        "error": t["error-solid"], "onError": t["error-solid-foreground"],
        "errorContainer": t["error-bg"], "onErrorContainer": t["error-text"],
        "success": t["success-icon"], "onSuccess": onfix, "successContainer": t["success-bg"], "onSuccessContainer": t["success-text"],
        "warning": t["warning-icon"], "info": t["info-icon"],
        "inverseSurface": t["text-primary"], "inverseOnSurface": t["background-default"], "inversePrimary": other["accent-default"],
        "primaryFixed": P["accent-200"], "primaryFixedDim": P["accent-300"],
        "onPrimaryFixed": P["accent-900"], "onPrimaryFixedVariant": P["accent-700"],
        "secondaryFixed": P["neutral-200"], "secondaryFixedDim": P["neutral-300"],
        "onSecondaryFixed": P["neutral-900"], "onSecondaryFixedVariant": P["neutral-700"],
        "tertiaryFixed": P["neutral-100"], "tertiaryFixedDim": P["neutral-400"],
        "onTertiaryFixed": P["neutral-950"], "onTertiaryFixedVariant": P["neutral-800"],
        "primary_paletteKeyColor": P["accent-500"], "secondary_paletteKeyColor": P["accent-400"],
        "tertiary_paletteKeyColor": P["neutral-500"], "neutral_paletteKeyColor": P["neutral-500"],
        "neutral_variant_paletteKeyColor": P["neutral-600"],
        "surfaceHover": t["surface-hover"], "errorHover": t["error-solid-hover"],     # the hover steps (dark: neutral-750, or Wernix's own night hover)
        "scrim": "".join(f"{int(v):02x}" for v in re.findall(r"[\d.]+", t["scrim"])[:3]), "shadow": "000000",
    }
    # Terminal colours: status 500 blended toward its 100 (dark) or 900 (light) anchor; brights go further.
    def st(f, amount):
        return mix(P[f + "-500"], P[f + ("-100" if dark else "-900")], amount)
    n = 0.30 if dark else 0.0
    b = 0.55 if dark else 0.30
    acc = t["accent-default"]
    ramp = lambda k: P[k]
    c.update({
        "term0": t["surface-raised"] if dark else t["border-default"], "term1": st("error", n), "term2": st("success", n),
        "term3": st("warning", n), "term4": acc, "term5": t["text-link"], "term6": st("info", n), "term7": t["text-secondary"],
        "term8": t["border-strong"], "term9": st("error", b), "term10": st("success", b), "term11": st("warning", b),
        "term12": t["text-link-hover"] if dark else t["text-link-hover"], "term13": t["text-tertiary"],
        "term14": st("info", b), "term15": t["text-primary"],
    })
    c = {k: h(v) for k, v in sorted(c.items(), key=lambda kv: kv[0].lower())}
    return {"name": tid, "flavour": state, "mode": mode, "colours": c}


def export_tokens():
    """docs/design/wernix-tokens.json: the CSS resolved for every palette and state (semantic + component tokens, and the primitives)."""
    out = {"name": "Wernix OS colour system", "source": "docs/design/wernix-colors.css (generated by data/themes/build_native.py; never edit by hand)",
           "default": {"palette": "wernix", "theme": "dark", "variant": "deep"}, "palettes": {}}
    for pid in PALETTES:
        entry = {"states": {}}
        for state in STATES:
            t = resolve(pid, state)
            prim = t.pop("_prim")
            night = {k: v for k, v in CSS.resolve(palette=pid, theme=STATES[state][0], variant=STATES[state][1]).items() if k.startswith("night-")} if pid == "wernix" else {}
            entry["states"][state] = {"primitives": prim, **({"night": night} if night else {}), "tokens": t}
        out["palettes"][pid] = entry
    json.dump(out, open(ROOT / "docs/design/wernix-tokens.json", "w"), indent=1); open(ROOT / "docs/design/wernix-tokens.json", "a").write("\n")


def update_index(swatches):
    """Native themes: refresh each flavour's swatch and mark the theme as having Deep and Tinted dark."""
    path = HERE / "index.json"
    index = json.load(open(path))
    for entry in index:
        tid = entry["id"]
        if tid not in THEMES: continue
        entry["variants"] = ["deep", "tinted"]
        for f in entry["flavours"]:
            f["swatch"] = swatches[tid][f["id"]]
            if f["id"] == "dark": f["swatchTinted"] = swatches[tid]["dark-tinted"]
    open(path, "w").write(json.dumps(index, indent=1, ensure_ascii=False) + "\n")


if __name__ == "__main__":
    swatches = {}
    for tid, pid in THEMES.items():
        (HERE / tid).mkdir(exist_ok=True)
        swatches[tid] = {}
        for state in STATES:
            theme = build(tid, pid, state)
            json.dump(theme, open(HERE / tid / f"{state}.json", "w"), indent=2); open(HERE / tid / f"{state}.json", "a").write("\n")
            c = theme["colours"]
            swatches[tid][state] = [c[k] for k in ("background", "surfaceContainerHigh", "primary", "secondary", "tertiary")]
            print(tid, state, "swatch", swatches[tid][state])
    export_tokens()
    update_index(swatches)
