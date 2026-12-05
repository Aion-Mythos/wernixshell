#!/usr/bin/env python3
"""Builds the seven native Wernix themes (Colour System 6) from docs/design/wernix-tokens.json.

    python3 data/themes/build_native.py

Writes data/themes/<id>/{dark,light}.json in the shell's Material-style roles. Nothing is hand-copied: every hex
comes from the token file. Only the 16 terminal slots (term0..15) blend a status colour toward its light or dark
anchor, because a terminal needs brighter and dimmer variants than the UI's status tokens provide.
The theme index (index.json) is edited by hand; swatches are printed at the end for it.
"""
import json, re
from pathlib import Path

HERE = Path(__file__).resolve().parent
TOK = json.load(open(HERE.parent.parent / "docs/design/wernix-tokens.json"))

# theme folder -> palette id in the token file. "wernixos" keeps its old id (it is the default theme and the base layer).
THEMES = {"wernixos": "wernix", "verdigris": "verdigris", "multani": "multani", "foundry": "foundry",
          "nightshade": "nightshade", "jamun": "jamun", "graphite": "graphite"}


def resolve(pid, mode):
    """Every semantic and component token of one palette in one mode, as plain hex (or rgba for scrim)."""
    p = TOK["palettes"][pid]
    prim = {}
    for ramp in ("accent", "neutral"):
        for k, v in p[ramp].items(): prim[f"{ramp}-{k}"] = v
    for fam, steps in p["status"].items():
        for k, v in steps.items(): prim[f"{fam}-{k}"] = v
    sem = dict(TOK["semantic"][mode])
    ov = TOK["overrides"].get(pid)
    if ov and mode == "dark":
        for k, v in ov["night_primitives"].items(): prim["night-" + k] = v
        for k, v in ov["dark"].items(): sem[k] = f"var(--{v})"          # "night-bg" / "accent-300" are primitives
    def get(name, depth=0):
        if depth > 8: raise RuntimeError("token loop at " + name)
        if name in prim: return prim[name]
        v = sem[name]
        m = re.fullmatch(r"var\(--([a-z0-9-]+)\)", v)
        return get(m.group(1), depth + 1) if m else v
    out = {k: get(k) for k in sem}
    out["scrim"] = sem["scrim"] if pid != "wernix" or mode == "light" else "rgba(2,6,10,0.72)"
    out["_prim"] = prim
    return out


def h(x): return x.lstrip("#").lower()
def rgb(x): x = h(x); return [int(x[i:i + 2], 16) for i in (0, 2, 4)]
def mix(a, b, t): return "".join(f"{round(p + (q - p) * t):02x}" for p, q in zip(rgb(a), rgb(b)))


def build(tid, pid, mode):
    t = resolve(pid, mode)
    P = t["_prim"]
    other = resolve(pid, "light" if mode == "dark" else "dark")
    dark = mode == "dark"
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
    return {"name": tid, "flavour": mode, "mode": mode, "colours": c}


if __name__ == "__main__":
    for tid, pid in THEMES.items():
        (HERE / tid).mkdir(exist_ok=True)
        for mode in ("dark", "light"):
            theme = build(tid, pid, mode)
            json.dump(theme, open(HERE / tid / f"{mode}.json", "w"), indent=2); open(HERE / tid / f"{mode}.json", "a").write("\n")
            c = theme["colours"]
            print(tid, mode, "swatch", [c[k] for k in ("background", "surfaceContainerHigh", "primary", "secondary", "tertiary")])
