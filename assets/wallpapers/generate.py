#!/usr/bin/env python3
"""Wernix Shell wallpapers: four styles for each theme, drawn from palettes, 3840 x 2160.

    python3 assets/wallpapers/generate.py                      # everything (needs numpy and Pillow)
    python3 assets/wallpapers/generate.py --theme wernix --style aurora
    python3 assets/wallpapers/generate.py --size 1920x1080     # quick test render
    python3 assets/wallpapers/generate.py --format png         # lossless (large files, see below)

Output: assets/wallpapers/<theme>/<style>.<jpg|png|webp>

Styles
    aurora    soft ribbons of light along the lower part of the screen
    hexagon   nested hexagons twisting inward like the Vortex logo, off to one side
    frost     faceted ice: crystal cells with sharp bright edges and fine frost grain
    minimal   near-black with one faint glow, a hairline and a tiny Vortex mark

Design rules (from looking at how macOS, iOS, Pixel and GNOME wallpapers work behind a clock):
    * a calm area where the clock sits: every style multiplies its detail by a "calm" mask around the upper middle of
      the screen, so a clock there never fights a pattern (the lock screen also dims and blurs on top);
    * low contrast overall: the brightest feature stays well under the text colour, so white text keeps its contrast;
    * no banding: dark smooth gradients show steps in 8 bits, so everything is computed in float and quantised once
      with triangular dither plus a little grain (about one level), which breaks the steps up;
    * colours come from the theme palette only (data/themes/<theme>/dark.json, or the palettes below).

Format: lossless PNG with grain is 15-25 MB per picture (about 500 MB for all 28), so JPEG quality 90, 4:4:4, is the
default (about 2-3 MB each). Use --format png when you want the lossless files.

Themes: "wernix" reads data/themes/wernixos/dark.json (and cools its near-black slightly, to the chilly side of the brand
palette), "verdigris" is the brand primary scale from docs/design/wernix-tokens.json. multani, foundry, nightshade,
jamun and graphite have no theme folder in data/themes yet: their palettes are defined here (PALETTES), named for what
they evoke, so the pictures exist when the themes do.
"""
import argparse, json, pathlib, sys
import numpy as np
from PIL import Image

HERE = pathlib.Path(__file__).resolve().parent
ROOT = HERE.parent.parent
STYLES = ["aurora", "hexagon", "frost", "minimal"]


def hexrgb(h):
    h = h.lstrip("#")
    return np.array([int(h[i:i + 2], 16) for i in (0, 2, 4)], dtype=np.float32) / 255.0


def mix(a, b, t):
    return a * (1 - t) + b * t


# name: (background, surface, accent, accent2, accent3, text)
PALETTES = {
    "multani":    ("0e0b08", "1a1511", "c9a87c", "a47c5a", "d9c7a3", "efe6d8"),
    "foundry":    ("0b0a0a", "171413", "e0753a", "b8472b", "e6b25a", "f0e9e4"),
    "nightshade": ("07060d", "12101c", "8b7bd8", "5d4fb0", "b39ddb", "e8e6f2"),
    "jamun":      ("0a0610", "150c1d", "9b4a9e", "6a2d7c", "c78ac9", "efe4f0"),
    "graphite":   ("08090a", "141618", "a9b4bf", "7d8892", "cfd6dc", "e9ecef"),
}
LABELS = {"wernix": "Wernix", "multani": "Multani", "foundry": "Foundry", "nightshade": "Nightshade",
          "jamun": "Jamun", "graphite": "Graphite", "verdigris": "Verdigris"}


def palette(theme):
    """Returns a dict of float RGB colours: bg, surface, accent, accent2, accent3, text."""
    if theme == "wernix":
        c = json.load(open(ROOT / "data/themes/wernixos/dark.json"))["colours"]
        cool = hexrgb("04070a")                          # the chilly side of near-black
        p = dict(bg=mix(hexrgb(c["background"]), cool, 0.6), surface=mix(hexrgb(c["surfaceContainer"]), cool, 0.4),
                 accent=hexrgb(c["primary"]), accent2=hexrgb(c["secondary"]), accent3=mix(hexrgb(c["secondary"]), hexrgb("ffffff"), 0.55),
                 text=hexrgb(c["onSurface"]))
    elif theme == "verdigris":
        tokens = {t["name"]: t["value"] for t in json.load(open(ROOT / "docs/design/wernix-tokens.json"))["color"]["tokens"]}
        p = dict(bg=mix(hexrgb(tokens["verdigris-900"]), hexrgb("000000"), 0.7), surface=mix(hexrgb(tokens["verdigris-900"]), hexrgb("000000"), 0.35),
                 accent=hexrgb(tokens["verdigris-500"]), accent2=hexrgb(tokens["verdigris-300"]), accent3=hexrgb(tokens["verdigris-200"]),
                 text=hexrgb(tokens["verdigris-50"]))
    else:
        bg, sf, a1, a2, a3, tx = PALETTES[theme]
        p = dict(bg=hexrgb(bg), surface=hexrgb(sf), accent=hexrgb(a1), accent2=hexrgb(a2), accent3=hexrgb(a3), text=hexrgb(tx))
    return p


class Canvas:
    """Coordinates for a W x H picture: x in 0..aspect, y in 0..1 (so shapes stay round at any size)."""
    def __init__(self, w, h):
        self.w, self.h = w, h
        self.x = (np.arange(w, dtype=np.float32) / h)[None, :].repeat(h, 0)
        self.y = (np.arange(h, dtype=np.float32) / h)[:, None].repeat(w, 1)
        self.aspect = w / h

    def calm(self, cx=0.5, cy=0.40, rx=0.34, ry=0.30):
        """1 far from the clock zone, 0 in its middle: multiply detail by it."""
        d = np.sqrt(((self.x - cx * self.aspect) / (rx * self.aspect)) ** 2 + ((self.y - cy) / ry) ** 2)
        return np.clip(d, 0, 1) ** 2 * (3 - 2 * np.clip(d, 0, 1))


def smooth_field(rng, w, h, scale, octaves=3):
    """Smooth random field in 0..1, made at low resolution and enlarged (cheap and band-free in float)."""
    out = np.zeros((h, w), np.float32); amp = 1.0; tot = 0.0
    for o in range(octaves):
        gw, gh = max(2, int(scale * (2 ** o) * w / h)), max(2, int(scale * (2 ** o)))
        g = rng.random((gh, gw)).astype(np.float32)
        im = Image.fromarray(g, "F").resize((w, h), Image.BICUBIC)
        out += amp * np.asarray(im); tot += amp; amp *= 0.5
    out /= tot
    return np.clip((out - out.min()) / (out.max() - out.min() + 1e-6), 0, 1)


def vertical_base(cv, p, top=0.0, bottom=0.55):
    """The dark ground: the background colour, a little lighter toward the bottom (surface colour)."""
    t = np.clip(cv.y, 0, 1)[..., None] * (bottom - top) + top
    return mix(p["bg"], p["surface"], t)


# ----------------------------------------------------------------------------------------------------------------------
def aurora(cv, p, rng):
    img = vertical_base(cv, p)
    calm = cv.calm(0.5, 0.36, 0.40, 0.34)[..., None]
    n1 = smooth_field(rng, cv.w, cv.h, 3); n2 = smooth_field(rng, cv.w, cv.h, 5)
    glow = np.zeros_like(img)
    xs = cv.x / cv.aspect
    ribbons = [(0.78, 0.075, 0.0, p["accent"], 0.60), (0.86, 0.060, 1.9, p["accent2"], 0.45), (0.70, 0.045, 3.7, p["accent3"], 0.25), (0.93, 0.090, 5.2, p["accent"], 0.30)]
    for base, width, phase, col, strength in ribbons:
        centre = base + 0.060 * np.sin(2.1 * xs * np.pi + phase) + 0.035 * np.sin(4.3 * xs * np.pi + 2 * phase) + 0.12 * (n1 - 0.5)
        d = (cv.y - centre) / (width * (0.75 + 0.5 * n2))
        band = np.exp(-d * d) * (0.55 + 0.45 * n2)
        # soft folds along the ribbon: slow brightness waves, not streaks
        folds = 0.75 + 0.25 * np.sin(xs * 9 * np.pi + 5 * n1 + phase)
        glow += (band * folds * strength)[..., None] * col
    haze = np.exp(-((cv.y - 0.98) / 0.30) ** 2)[..., None] * p["accent"] * 0.08
    return img + (glow * 0.34 + haze) * (0.20 + 0.80 * calm)


def hex_sdf(x, y, ang):
    """Distance-like value of a regular hexagon (circumradius 1 at value 1), rotated by ang."""
    c, s = np.cos(ang), np.sin(ang)
    u, v = x * c - y * s, x * s + y * c
    k = np.stack([np.abs(v), np.abs(u * 0.8660254 + v * 0.5), np.abs(u * 0.8660254 - v * 0.5)])
    return k.max(0) / 0.8660254


def hexagon(cv, p, rng):
    img = vertical_base(cv, p, 0.0, 0.35)
    # The Vortex: hexagons that twist inward a little more each time, off to the lower right and partly off the edge.
    cx, cy, R = 1.30 * cv.aspect * 0.78, 0.78, 0.62
    x, y = cv.x - cx, cv.y - cy
    calm = cv.calm(0.5, 0.38, 0.36, 0.32)
    dist = np.sqrt(x * x + y * y)
    fade = np.clip(1.0 - dist / (R * 1.5), 0, 1) ** 1.2                              # lines fade out away from the centre
    img = img + np.exp(-(dist * dist) / (2 * (R * 0.6) ** 2))[..., None] * p["accent"] * 0.06
    px = 1.5 / 1080                                                                  # line half-width: about 1.5 px at 1080p
    lines = np.zeros_like(cv.x)
    for i in range(11):
        r = R * (1 - i * 0.082)
        major = i % 3 == 0
        d = hex_sdf(x, y, i * 0.12)
        lines = np.maximum(lines, np.clip(1 - np.abs(d - r) / (px * (2.0 if major else 1.2)), 0, 1) * (1.0 if major else 0.5))
    img = img + (lines * fade * (0.30 + 0.70 * calm))[..., None] * mix(p["accent"], p["accent2"], 0.45) * 0.60
    # the solid core hexagon, like the logo's centre
    core = hex_sdf(x, y, 0.0)
    img = img + (np.clip((0.075 - core) / (px * 2), 0, 1) * 0.30)[..., None] * p["accent"]
    # a faint hexagon grid across the picture: vertices of a honeycomb as tiny dots, absent behind the clock
    gs = 0.11
    row = np.floor(cv.y / (gs * 0.866))
    xs = cv.x / gs + (row % 2) * 0.5
    fx, fy = (xs % 1.0) - 0.5, ((cv.y / (gs * 0.866)) % 1.0) - 0.5
    dots = np.clip(1 - np.sqrt((fx * gs) ** 2 + (fy * gs * 0.866) ** 2) / (px * 2.4), 0, 1)
    img = img + (dots * calm * 0.55 * (1 - fade * 0.6))[..., None] * p["text"] * 0.10
    return img


def frost(cv, p, rng):
    h, w = cv.h, cv.w
    # Voronoi cells from a jittered grid of seeds; edges are where the nearest two seeds are almost equally far.
    gx, gy = 15, 9
    seeds = np.zeros((gx * gy, 2), np.float32)
    seeds[:, 0] = (np.arange(len(seeds)) // gy + 0.15 + 0.7 * rng.random(len(seeds))) / gx * cv.aspect
    seeds[:, 1] = (np.arange(len(seeds)) % gy + 0.15 + 0.7 * rng.random(len(seeds))) / gy
    tone = rng.random(len(seeds)).astype(np.float32)
    ang = rng.random(len(seeds)).astype(np.float32) * 2 * np.pi
    f1 = np.full((h, w), 9.0, np.float32); f2 = np.full((h, w), 9.0, np.float32); cell = np.zeros((h, w), np.float32); tilt = np.zeros((h, w), np.float32)
    for k in range(0, h, 120):                                                       # in bands, to keep memory small
        sl = slice(k, min(h, k + 120))
        d = np.sqrt((cv.x[sl][..., None] - seeds[:, 0]) ** 2 + (cv.y[sl][..., None] - seeds[:, 1]) ** 2)
        order = np.argsort(d, axis=2)[:, :, :2]
        a = np.take_along_axis(d, order[:, :, :1], 2)[..., 0]; b = np.take_along_axis(d, order[:, :, 1:2], 2)[..., 0]
        f1[sl], f2[sl] = a, b; near = order[:, :, 0]; cell[sl] = tone[near]
        tilt[sl] = ((cv.x[sl] - seeds[near, 0]) * np.cos(ang[near]) + (cv.y[sl] - seeds[near, 1]) * np.sin(ang[near])) * 5.0     # each facet is lit from its own side
    edge = np.clip(1 - (f2 - f1) / 0.0036, 0, 1)       # thin bright cracks
    calm = cv.calm(0.5, 0.40, 0.36, 0.32)
    fine = smooth_field(rng, w, h, 60, 2)
    base = vertical_base(cv, p, 0.05, 0.45)
    ice = mix(p["accent2"], p["accent3"], 0.5)
    facets = (cell - 0.5) * 0.20 + tilt * 0.18 + (fine - 0.5) * 0.08                              # brightness differences between facets
    img = base + (facets * (0.08 + 0.92 * calm))[..., None] * ice * 0.5
    img = img + (edge * (0.04 + 0.30 * calm) * (0.5 + 0.5 * fine))[..., None] * ice * 0.55
    # a slow diagonal sheen across the ice, brightest toward the lower right
    sheen = np.clip(1 - np.abs((cv.x / cv.aspect * 0.8 + cv.y * 0.6) - 1.0) / 0.45, 0, 1) ** 2
    img = img + (sheen * (0.3 + 0.7 * (1 - calm)))[..., None] * ice * 0.05
    # a cold highlight low on the screen
    img = img + np.exp(-((cv.y - 1.0) / 0.40) ** 2)[..., None] * p["accent"] * 0.07
    return img


def minimal(cv, p, rng):
    img = vertical_base(cv, p, 0.0, 0.30)
    x, y = cv.x, cv.y
    img = img + np.exp(-(((x - 0.30 * cv.aspect) / 0.55) ** 2 + ((y - 1.0) / 0.45) ** 2))[..., None] * p["accent"] * 0.075     # one faint glow, lower left
    img = img + np.exp(-(((x - 0.80 * cv.aspect) / 0.50) ** 2 + ((y - 0.1) / 0.40) ** 2))[..., None] * p["accent2"] * 0.025
    vig = np.clip(((x / cv.aspect - 0.5) ** 2 + (y - 0.5) ** 2) * 1.6, 0, 1)[..., None]
    img = img * (1 - 0.35 * vig)
    # a hairline near the bottom and a very small Vortex mark in the middle of it
    line = np.clip(1 - np.abs(y - 0.925) / (1.2 / 1080), 0, 1) * np.clip(1 - np.abs(x / cv.aspect - 0.5) / 0.42, 0, 1) ** 0.6
    img = img + (line * 0.10)[..., None] * p["text"]
    mx, my = x - 0.5 * cv.aspect, y - 0.925
    for i, (r, ang) in enumerate([(0.020, 0.0), (0.014, 0.26), (0.008, 0.52)]):
        d = hex_sdf(mx, my, ang)
        ring = np.clip(1 - np.abs(d - r) / (1.5 / 1080), 0, 1)
        img = img + (ring * 0.35)[..., None] * p["text"] * 0.8
    return img


RENDER = {"aurora": aurora, "hexagon": hexagon, "frost": frost, "minimal": minimal}


def finish(img, rng, grain=1.1):
    """Float 0..1 RGB to 8 bits: triangular dither plus a little grain, quantised once. Breaks up banding."""
    h, w, _ = img.shape
    out = np.empty((h, w, 3), np.uint8)
    for k in range(0, h, 270):
        sl = slice(k, min(h, k + 270))
        n = rng.random((sl.stop - sl.start, w, 1), dtype=np.float32) + rng.random((sl.stop - sl.start, w, 1), dtype=np.float32) - 1.0   # triangular, +-1 level
        g = rng.standard_normal((sl.stop - sl.start, w, 1)).astype(np.float32) * (grain - 1.0 if grain > 1.0 else 0.0)
        out[sl] = np.clip(np.rint(img[sl] * 255.0 + n + g), 0, 255).astype(np.uint8)
    return Image.fromarray(out, "RGB")


def main():
    ap = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    ap.add_argument("--theme", choices=list(LABELS) + ["all"], default="all")
    ap.add_argument("--style", choices=STYLES + ["all"], default="all")
    ap.add_argument("--size", default="3840x2160")
    ap.add_argument("--format", choices=["jpg", "png", "webp"], default="jpg")
    ap.add_argument("--quality", type=int, default=90)
    ap.add_argument("--out", default=str(HERE))
    a = ap.parse_args()
    w, h = (int(v) for v in a.size.lower().split("x"))
    themes = list(LABELS) if a.theme == "all" else [a.theme]
    styles = STYLES if a.style == "all" else [a.style]
    cv = Canvas(w, h)
    for t in themes:
        p = palette(t)
        (pathlib.Path(a.out) / t).mkdir(parents=True, exist_ok=True)
        for s in styles:
            rng = np.random.default_rng(sum(map(ord, t)) * 131 + sum(map(ord, s)) * 17)      # the same pictures every run
            img = RENDER[s](cv, p, rng)
            im = finish(np.clip(img, 0, 1), rng)
            dest = pathlib.Path(a.out) / t / f"{s}.{a.format}"
            if a.format == "png": im.save(dest, optimize=True)
            elif a.format == "webp": im.save(dest, quality=a.quality, method=6)
            else: im.save(dest, quality=a.quality, subsampling=0, optimize=True, progressive=True)
            print(f"{dest.relative_to(pathlib.Path(a.out))}  {dest.stat().st_size / 1e6:.1f} MB", flush=True)


if __name__ == "__main__":
    sys.exit(main())
