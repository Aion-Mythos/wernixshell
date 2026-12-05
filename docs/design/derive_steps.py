#!/usr/bin/env python3
"""Derives the extra colour steps of wernix-colors.css from the ramps in that same file, so they are never guessed.

    python3 docs/design/derive_steps.py            # print every derived value
    python3 docs/design/derive_steps.py --check    # exit 1 if the CSS holds a different value (CI)

Needs coloraide (pip install coloraide). Derived steps (all OKLCH, gamut-mapped to sRGB):
  --neutral-750   midpoint of neutral-800 and neutral-700: the dark "hover" surface (deep set and tinted set)
  --accent-750    midpoint of accent-800 and accent-700: the selected-row surface in tinted dark
  --error-600     one step darker than error-500 (the accent ramps drop 0.075 L and keep ~0.93 of the chroma per step)
  tinted --neutral-500 / --neutral-600   lifted like 700..950: the lift is 0 at neutral-400 and grows linearly in L to
                  the palette's own lift at neutral-700; chroma grows the same way; hue is kept
"""
import re, sys
from math import isnan
from pathlib import Path
sys.path.insert(0, str(Path(__file__).resolve().parent.parent.parent / "data/themes"))
from coloraide import Color
from wernix_css import Css, PALETTES

CSS_PATH = Path(__file__).resolve().parent / "wernix-colors.css"
ERROR_STEP_L, ERROR_STEP_C = 0.076, 0.93


def lch(h):
    c = Color(h).convert("oklch")
    return c["lightness"], c["chroma"], (0.0 if isnan(c["hue"]) else c["hue"])


def to_hex(L, C, H):
    return Color("oklch", [L, max(C, 0.0), H]).convert("srgb").fit("srgb", method="oklch-chroma").to_string(hex=True)


def blend(a, b, t=0.5):
    """OKLCH point t of the way from a to b (shortest hue path; a grey takes the other colour's hue)."""
    (L1, C1, H1), (L2, C2, H2) = lch(a), lch(b)
    dh = (H2 - H1 + 180) % 360 - 180 if C1 > 1e-4 and C2 > 1e-4 else 0.0
    H = H1 + dh * t if C1 > 1e-4 else H2
    return to_hex(L1 + (L2 - L1) * t, C1 + (C2 - C1) * t, H)


def midpoint(a, b): return blend(a, b, 0.5)


def error_600(e500):
    L, C, H = lch(e500)
    return to_hex(L - ERROR_STEP_L, C * ERROR_STEP_C, H)


def lifted(deep, tinted, step):
    """Tinted value of neutral-`step` (500 or 600) from the palette's deep ramp and its tinted 700."""
    L4, _, _ = lch(deep["neutral-400"]); L7, C7, H7 = lch(deep["neutral-700"]); T7 = lch(tinted["neutral-700"])
    Ls, Cs, Hs = lch(deep[f"neutral-{step}"])
    t = (L4 - Ls) / (L4 - L7)                                  # 0 at neutral-400, 1 at neutral-700
    cx = T7[1] / C7 if C7 > 1e-4 else 1.0
    return to_hex(Ls + (T7[0] - L7) * t, Cs * (1 + (cx - 1) * t), Hs)


def derive(css):
    out = {}
    for p in PALETTES:
        deep, tint = css.resolve(p, "dark", None), css.resolve(p, "dark", "tinted")
        out[p] = {"neutral-750": midpoint(deep["neutral-800"], deep["neutral-700"]),
                  "accent-775": blend(deep["accent-800"], deep["accent-700"], 0.25),
                  "error-600": error_600(deep["error-500"])}
        if p != "wernix":                                       # Wernix dark reads --night-* only
            out[p]["tinted-neutral-750"] = midpoint(tint["neutral-800"], tint["neutral-700"])
    return out


def check(css):
    """Differences between the derived values and what the CSS holds (empty = in sync)."""
    bad = []
    for p, d in derive(css).items():
        deep, tint = css.resolve(p, "dark", None), css.resolve(p, "dark", "tinted")
        for k in ("neutral-750", "accent-775", "error-600"):
            if deep[k] != d[k]: bad.append(f"{p} --{k}: css {deep[k]}, derived {d[k]}")
        if p != "wernix":
            if tint["neutral-750"] != d["tinted-neutral-750"]: bad.append(f"{p} tinted --neutral-750: css {tint['neutral-750']}, derived {d['tinted-neutral-750']}")
            for step in (500, 600):
                got = lifted(deep, tint, step)
                if tint[f"neutral-{step}"] != got: bad.append(f"{p} tinted --neutral-{step}: css {tint[f'neutral-{step}']}, derived {got}")
    return bad


if __name__ == "__main__":
    css = Css.load(CSS_PATH)
    if "--check" in sys.argv:
        bad = check(css)
        print("\n".join(bad) or "derived steps are in sync")
        sys.exit(1 if bad else 0)
    for p, v in derive(css).items(): print(p, v)
