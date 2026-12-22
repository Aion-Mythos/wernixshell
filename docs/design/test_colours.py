#!/usr/bin/env python3
"""Wernix OS colour system tests: OKLCH ramps, WCAG contrast and the design rules of wernix-colors.css.

    python3 docs/design/test_colours.py [path/to/wernix-colors.css]     (needs: pip install coloraide)

Everything is resolved from the CSS itself (cascade, var(), color-mix), for every palette in light, deep and tinted dark.
Exit code 1 if anything fails, so it can gate CI.

1. Ramps (adapted from test_ramps.py of Colour System 6), for each accent ramp, the deep neutral ramp and the tinted neutral ramp:
   lightness strictly decreasing 50 -> 900/950; no kinks (a step is at most 1.6x its larger neighbour and at least 0.02 L);
   accent hue drift <= 12 deg where chroma > 0.03; every colour inside sRGB. The derived 750 steps are not part of a ramp:
   they are checked to sit strictly between 800 and 700.
2. Derived steps match docs/design/derive_steps.py.
3. Contrast (WCAG 2.1): text-primary/-secondary/-tertiary on background, surface, raised, overlay and selected >= 4.5;
   text-on-selected on selected, accent-subtle-foreground on accent-subtle, accent-foreground on accent-default,
   error-solid-foreground on error-solid and error-solid-hover, status text/strong on their fills >= 4.5;
   border-control >= 3 on background and surface (reported on raised and overlay too; the floor there is 2.8).
4. Rules: selected rows are above the surface and faint (1.15-1.37:1 on surface-default in dark); hover differs from raised and
   overlay in dark; background-subtle is darker than background-default everywhere; danger hover is darker than danger;
   the scrim is the palette's own neutral-950.
"""
import sys
from math import isnan
from pathlib import Path
HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE.parent.parent / "data/themes")); sys.path.insert(0, str(HERE))
from coloraide import Color
from wernix_css import Css, PALETTES, contrast, luminance, hex_to_rgb
import derive_steps

css = Css.load(sys.argv[1] if len(sys.argv) > 1 else HERE / "wernix-colors.css")
STATES = (("light", "light", None), ("deep", "dark", None), ("tinted", "dark", "tinted"))
fails = []
def fail(msg): fails.append(msg); print("  FAIL", msg)

def oklch(h):
    c = Color(h).convert("oklch"); return c["lightness"], c["chroma"], c["hue"]

def hue_drift(hues):
    hs = [h for h in hues if h == h]
    if len(hs) < 2: return 0.0
    ref = hs[len(hs) // 2]
    return max(abs((h - ref + 180) % 360 - 180) for h in hs)

def test_ramp(ramp, check_hue):
    keys = sorted(ramp, key=int)
    L = [oklch(ramp[k])[0] for k in keys]; C = [oklch(ramp[k])[1] for k in keys]; H = [oklch(ramp[k])[2] for k in keys]
    steps = [L[i] - L[i + 1] for i in range(len(L) - 1)]
    errs = []
    if min(steps) <= 0: errs.append("lightness not decreasing")
    for i, st in enumerate(steps):
        nb = max(steps[j] for j in (i - 1, i + 1) if 0 <= j < len(steps))
        if st > 1.6 * nb: errs.append(f"kink at {keys[i]}->{keys[i+1]} ({st:.3f} vs {nb:.3f})")
    if min(steps) < 0.02: errs.append(f"shades too close ({min(steps):.3f})")
    if check_hue and hue_drift([h for h, c in zip(H, C) if c > 0.03]) > 12: errs.append("hue drift")
    if not all(Color(ramp[k]).in_gamut("srgb", tolerance=0.0005) for k in keys): errs.append("out of sRGB gamut")
    return errs, L, C

def ramp_of(t, fam):
    return {k.split("-")[1]: v for k, v in t.items() if k.startswith(fam + "-") and k.split("-")[1].isdigit() and int(k.split("-")[1]) not in (750,)}

print("1. Ramps")
for p in PALETTES:
    deep, tint = css.resolve(p, "dark", None), css.resolve(p, "dark", "tinted")
    for label, t, fam in (("accent", deep, "accent"), ("neutral deep", deep, "neutral"), ("neutral tinted", tint, "neutral")):
        if p == "wernix" and label == "neutral tinted": continue          # Wernix dark reads --night-* only; its neutrals are never lifted
        r = ramp_of(t, fam)
        r = {k: v for k, v in r.items() if int(k) in (50,100,200,300,400,500,600,700,800,900,950)}
        errs, L, C = test_ramp(r, check_hue=(fam == "accent" and p != "graphite"))
        st = [L[i] - L[i + 1] for i in range(len(L) - 1)]
        print(f"  {p:10} {label:15} L {L[0]:.2f}->{L[-1]:.2f}  steps {min(st):.3f}-{max(st):.3f}  peak C {max(C):.3f}  {'PASS' if not errs else 'FAIL: ' + '; '.join(errs)}")
        if errs: fails.append(f"ramp {p} {label}: {errs}")
    for label, t in (("deep", deep), ("tinted", tint)):
        if p == "wernix" and label == "tinted": continue
        a, b, c = (oklch(t[f"neutral-{k}"])[0] for k in (800, 750, 700))
        if not a < b < c: fail(f"{p} {label}: neutral-750 not between 800 and 700")
    if not (oklch(deep["accent-800"])[0] < oklch(deep["accent-775"])[0] < oklch(deep["accent-700"])[0]): fail(f"{p}: accent-775 not between 800 and 700")

print("2. Derived steps match derive_steps.py")
dv = derive_steps.derive(css)
for p in PALETTES:
    deep, tint = css.resolve(p, "dark", None), css.resolve(p, "dark", "tinted")
    exp = {"neutral-750": deep["neutral-750"], "accent-775": deep["accent-775"], "error-600": deep["error-600"]}
    for k, v in exp.items():
        if dv[p][k] != v: fail(f"{p} --{k} is {v}, derived {dv[p][k]}")
    if p != "wernix":
        if dv[p]["tinted-neutral-750"] != tint["neutral-750"]: fail(f"{p} tinted neutral-750 is {tint['neutral-750']}, derived {dv[p]['tinted-neutral-750']}")
        for s in (500, 600):
            d = derive_steps.lifted(deep, tint, s)
            if d != tint[f"neutral-{s}"]: fail(f"{p} tinted neutral-{s} is {tint[f'neutral-{s}']}, derived {d}")
print("  done")

print("3. Contrast")
rows = {}
def need(p, state, a, b, minimum, t, what=None):
    r = contrast(t[a], t[b])
    rows.setdefault((state, f"{a} on {b}"), []).append(r)
    if r < minimum: fail(f"{p} {state}: {a} {t[a]} on {b} {t[b]} = {r:.2f} < {minimum}")
for p in PALETTES:
    for state, theme, variant in STATES:
        t = css.resolve(p, theme, variant)
        for txt in ("text-primary", "text-secondary", "text-tertiary"):
            for bg in ("background-default", "surface-default", "surface-raised", "surface-overlay", "surface-selected"):
                need(p, state, txt, bg, 4.5, t)
        need(p, state, "text-on-selected", "surface-selected", 4.5, t)
        need(p, state, "accent-subtle-foreground", "accent-subtle", 4.5, t)
        need(p, state, "accent-foreground", "accent-default", 4.5, t)
        need(p, state, "accent-foreground", "accent-hover", 4.5, t) if theme == "light" else None
        need(p, state, "error-solid-foreground", "error-solid", 4.5, t)
        need(p, state, "error-solid-foreground", "error-solid-hover", 4.5, t)
        for f in ("success", "warning", "error", "info"):
            for fill in ("bg", "bg-subtle"):
                need(p, state, f"{f}-text", f"{f}-{fill}", 4.5, t)
                need(p, state, f"{f}-strong", f"{f}-{fill}", 4.5, t)
        for bg in ("background-default", "surface-default"):
            need(p, state, "border-control", bg, 3.0, t)
        for bg in ("surface-raised", "surface-overlay"):                  # not required, reported so a weak spot is visible
            need(p, state, "border-control", bg, 2.8, t)
print(f"  {sum(len(v) for v in rows.values())} checks; tightest per pair (min over palettes):")
for state in ("light", "deep", "tinted"):
    worst = sorted(((min(v), k[1]) for k, v in rows.items() if k[0] == state))[:4]
    print(f"   {state:6}", "; ".join(f"{k} {m:.2f}" for m, k in worst))

print("4. Rules")
for p in PALETTES:
    for state, theme, variant in STATES:
        t = css.resolve(p, theme, variant)
        bg, sub = t["background-default"], t["background-subtle"]
        if not luminance(sub) < luminance(bg): fail(f"{p} {state}: background-subtle {sub} is not darker than background-default {bg}")
        if not luminance(t["error-solid-hover"]) < luminance(t["error-solid"]): fail(f"{p} {state}: error-solid-hover not darker than error-solid")
        sc = t["scrim"]
        n950 = t["neutral-950"] if not (p == "wernix" and theme == "dark") else None
        if n950 and not sc.startswith("rgba(%d,%d,%d," % hex_to_rgb(n950)): fail(f"{p} {state}: scrim {sc} is not from neutral-950 {n950}")
        if not sc.endswith(("0.72)" if theme == "dark" else "0.48)")): fail(f"{p} {state}: scrim alpha {sc}")
        for k in ("success", "warning", "error", "info"):
            if t[f"{k}-bg-subtle"] == t[f"{k}-bg"] or t[f"{k}-strong"] == t[f"{k}-text"]: fail(f"{p} {state}: {k} duplicates")
        if theme == "dark":
            s, sel, hov = t["surface-default"], t["surface-selected"], t["surface-hover"]
            r = contrast(sel, s)
            if not (luminance(sel) > luminance(s) and 1.15 <= r <= 1.37): fail(f"{p} {state}: selected {sel} on surface {s} = {r:.3f}")
            if t["accent-subtle"] != sel: fail(f"{p} {state}: accent-subtle differs from selected")
            if hov in (t["surface-raised"], t["surface-overlay"]) or contrast(hov, t["surface-raised"]) < 1.08: fail(f"{p} {state}: hover {hov} not distinct from raised {t['surface-raised']}")
        print(f"  {p:10} {state:6} selected/surface {contrast(t['surface-selected'], t['surface-default']):.2f}  hover/raised {contrast(t['surface-hover'], t['surface-raised']):.2f}  border-control/bg {contrast(t['border-control'], t['background-default']):.2f}  scrim {t['scrim']}")

print(f"\n{len(fails)} failure(s)")
sys.exit(1 if fails else 0)
