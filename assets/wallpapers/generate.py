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

Format: lossless PNG with grain is 15-25 MB per picture (about 500 MB for all 28), so JPEG quality 80, 4:4:4, is the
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
    "multani":    ("05070e", "0d1220", "2f5bff", "1b3bb5", "9cc4ff", "e6efff"),     # electric cobalt
    "foundry":    ("090b0d", "151a1f", "8d9eac", "56646f", "c4cfd8", "e8edf0"),     # cool steel; the molten orange is HOT below
    "nightshade": ("07060d", "12101c", "8b7bd8", "5d4fb0", "b39ddb", "e8e6f2"),
    "jamun":      ("0a0610", "150c1d", "9b4a9e", "6a2d7c", "c78ac9", "efe4f0"),
    "graphite":   ("08090a", "141618", "a9b4bf", "7d8892", "cfd6dc", "e9ecef"),
}
HOT = {"foundry": "ff6a1f"}                              # a sparing hot glow on top of the palette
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
    p["hot"] = hexrgb(HOT[theme]) if theme in HOT else p["accent"]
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
def noise1d(rng, n, w):
    """Smooth random curve over x (0..1), n control points, w samples."""
    return np.interp(np.linspace(0, n - 1, w), np.arange(n), rng.random(n)).astype(np.float32)


def stars(cv, rng, amount, mask):
    """A few tiny dim points, only where mask is high."""
    r = rng.random((cv.h, cv.w)).astype(np.float32)
    return (r > 1 - amount).astype(np.float32) * rng.random((cv.h, cv.w)).astype(np.float32) ** 3 * mask


def aurora(cv, p, rng):
    img = vertical_base(cv, p, 0.0, 0.25)
    xs = cv.x / cv.aspect
    calm = cv.calm(0.5, 0.40, 0.36, 0.30)
    n1 = smooth_field(rng, cv.w, cv.h, 3)
    # colour along the picture: accent -> accent3 (pale) -> accent2, so a ribbon changes hue as it travels
    def hue(t):
        t = np.clip(t, 0, 1)[..., None]
        return np.where(t < 0.5, mix(p["accent2"], p["accent3"], t * 2), mix(p["accent3"], p["accent"], (t - 0.5) * 2))
    glow = np.zeros_like(img)
    ribbons = [  # base y, height of the soft top, strength, phase, hue offset
        (0.90, 0.30, 0.95, 0.0, 0.00), (0.80, 0.22, 0.70, 2.1, 0.35), (0.97, 0.20, 0.60, 4.0, 0.70), (0.62, 0.16, 0.38, 5.3, 0.15)]
    for base, top, strength, phase, ho in ribbons:
        yc = base + 0.055 * np.sin(2.0 * xs * np.pi + phase) + 0.030 * np.sin(5.0 * xs * np.pi + 1.7 * phase) + 0.10 * (n1 - 0.5)
        d = yc - cv.y                                                                # > 0 above the ribbon's lower edge
        curtain = np.where(d > 0, np.exp(-d / top), np.exp(-(d / 0.025) ** 2))       # soft fade upward, crisp lower edge
        rays = 0.45 + 0.55 * (noise1d(rng, 90, cv.w)[None, :] * 0.6 + noise1d(rng, 31, cv.w)[None, :] * 0.4)
        rays = 1.0 - (1.0 - rays) * np.clip(d / 0.12, 0, 1)                          # vertical rays only above the edge
        lift = 0.55 + 0.45 * np.sin(xs * 3.2 * np.pi + phase) ** 2                    # slow swells along the ribbon
        edge = np.exp(-(d / 0.018) ** 2) * 0.9                                       # a thin hot line along the lower edge
        col = hue(0.5 + 0.5 * np.sin(xs * 2.4 * np.pi + phase) + ho)
        glow += ((curtain * rays * lift * 0.55 + edge * 0.5) * strength)[..., None] * col
    img = img + glow * (0.12 + 0.88 * calm[..., None]) * 0.55
    img = img + np.exp(-((cv.y - 1.05) / 0.35) ** 2)[..., None] * p["hot"] * (0.05 if p["hot"] is p["accent"] else 0.09)
    img = img + stars(cv, rng, 0.0009, np.clip(1.3 - cv.y * 1.6, 0, 1) * calm)[..., None] * p["text"] * 0.55
    return img


def hex_sdf(x, y, ang):
    """Regular hexagon value, rotated by ang: equals the circumradius on the hexagon's outline (pointy vertices on the
    x axis when ang = 0). x and y must be in the same units."""
    c, s = np.cos(ang), np.sin(ang)
    u, v = x * c - y * s, x * s + y * c
    k = np.stack([np.abs(v), np.abs(u * 0.8660254 + v * 0.5), np.abs(u * 0.8660254 - v * 0.5)])
    return k.max(0) / 0.8660254


def hexagon(cv, p, rng):
    """The Vortex: nested regular hexagons, each turned a little more, around a solid core; right third of the picture."""
    img = vertical_base(cv, p, 0.0, 0.30)
    cx, cy, R = 0.795 * cv.aspect, 0.52, 0.36
    x, y = cv.x - cx, cv.y - cy
    calm = cv.calm(0.45, 0.40, 0.30, 0.30)
    px = 1.6 / 1080                                                                  # line half-width: about 1.6 px at 1080p
    img = img + np.exp(-(x * x + y * y) / (2 * 0.30 ** 2))[..., None] * mix(p["accent"], p["accent2"], 0.5) * 0.10   # soft glow behind it
    lines = np.zeros_like(cv.x); n = 10
    for i in range(n):
        r = R * (1 - i / (n + 1.2)) ** 1.15                                        # circumradius, rings get closer together inward
        d = hex_sdf(x, y, i * 0.050) * 0.8660254                                    # distance in real units
        line = np.clip(1 - np.abs(d - r * 0.8660254) / (px * 1.2), 0, 1)
        lines = np.maximum(lines, line * (0.95 - 0.35 * i / n))
    ring_col = mix(p["accent"], p["accent3"], 0.35)
    img = img + (lines * (0.12 + 0.88 * calm))[..., None] * ring_col * 0.85
    core_r = R * 0.12
    core = np.clip((core_r * 0.8660254 - hex_sdf(x, y, n * 0.050) * 0.8660254) / (px * 1.5), 0, 1)
    img = img + (core * 0.55)[..., None] * mix(p["hot"], p["accent3"], 0.5 if p["hot"] is p["accent"] else 0.15)
    img = img + np.exp(-(x * x + y * y) / (2 * 0.05 ** 2))[..., None] * mix(p["hot"], p["accent3"], 0.5) * 0.14
    return img


def frost(cv, p, rng):
    """Ice: angular crystal facets lit from different sides, bright edges on some, frost speckle, dark calm centre."""
    h, w = cv.h, cv.w
    gx, gy = 17, 10
    idx = np.arange(gx * gy)
    seeds = np.zeros((gx * gy, 2), np.float32)
    seeds[:, 0] = (idx // gy + 0.1 + 0.8 * rng.random(len(idx))) / gx * cv.aspect
    seeds[:, 1] = (idx % gy + 0.1 + 0.8 * rng.random(len(idx))) / gy
    tone = rng.random(len(idx)).astype(np.float32)
    ang = rng.random(len(idx)).astype(np.float32) * 2 * np.pi
    pair = rng.random((len(idx), len(idx))).astype(np.float32); pair = np.maximum(pair, pair.T)   # one random value per touching pair
    f1 = np.full((h, w), 9.0, np.float32); f2 = np.full((h, w), 9.0, np.float32)
    shade = np.zeros((h, w), np.float32); lit = np.zeros((h, w), np.float32)
    for k in range(0, h, 90):
        sl = slice(k, min(h, k + 90))
        d = np.sqrt((cv.x[sl][..., None] - seeds[:, 0]) ** 2 + (cv.y[sl][..., None] - seeds[:, 1]) ** 2)
        order = np.argsort(d, axis=2)[:, :, :2]
        a = np.take_along_axis(d, order[:, :, :1], 2)[..., 0]; b = np.take_along_axis(d, order[:, :, 1:2], 2)[..., 0]
        f1[sl], f2[sl] = a, b
        near, second = order[:, :, 0], order[:, :, 1]
        shade[sl] = tone[near]
        lit[sl] = pair[near, second]
        along = (cv.x[sl] - seeds[near, 0]) * np.cos(ang[near]) + (cv.y[sl] - seeds[near, 1]) * np.sin(ang[near])
        shade[sl] += along * 6.0                                                     # a gradient across each facet
    gap = (f2 - f1)
    edge = np.clip(1 - gap / 0.0030, 0, 1)
    glint = edge * np.clip((lit - 0.62) / 0.38, 0, 1)                                # only some edges catch the light
    calm = cv.calm(0.5, 0.40, 0.34, 0.30)
    depth = np.clip(((cv.x / cv.aspect - 0.5) ** 2 * 2.0 + (cv.y - 0.42) ** 2 * 1.4) * 1.8, 0, 1)   # brighter toward the edges
    fine = smooth_field(rng, w, h, 70, 2)
    base = vertical_base(cv, p, 0.03, 0.35)
    ice = mix(p["accent2"], p["accent3"], 0.55)
    facets = np.clip(shade, -0.6, 1.6) - 0.5
    img = base + (facets * (0.06 + 0.45 * depth) * (0.25 + 0.75 * calm))[..., None] * ice * 0.55
    img = img + ((edge * 0.30 + glint * 1.30) * (0.03 + 0.97 * calm) * (0.3 + 0.7 * depth))[..., None] * mix(ice, p["text"], 0.5) * 0.55
    # frost speckle: tiny bright grains, thicker toward cracks and the edges
    r = rng.random((h, w)).astype(np.float32)
    grains = (r > 1 - (0.0025 + 0.012 * np.clip(1 - gap / 0.05, 0, 1))).astype(np.float32) * (0.4 + 0.6 * rng.random((h, w)).astype(np.float32))
    img = img + (grains * (0.15 + 0.85 * calm) * (0.25 + 0.75 * depth))[..., None] * p["text"] * 0.45
    img = img + (np.clip(fine - 0.5, 0, 1) * 0.10 * (0.2 + 0.8 * depth))[..., None] * ice
    img = img + np.exp(-((cv.y - 1.0) / 0.40) ** 2)[..., None] * p["hot"] * (0.06 if p["hot"] is p["accent"] else 0.10)
    return img


def minimal(cv, p, rng):
    img = vertical_base(cv, p, 0.05, 0.35)
    x, y = cv.x, cv.y
    img = img + np.exp(-(((x - 0.74 * cv.aspect) / 0.60) ** 2 + ((y - 0.72) / 0.42) ** 2))[..., None] * p["hot"] * (0.13 if p["hot"] is p["accent"] else 0.10)      # off-centre glow, lower right
    img = img + np.exp(-(((x - 0.15 * cv.aspect) / 0.50) ** 2 + ((y - 0.15) / 0.35) ** 2))[..., None] * p["accent2"] * 0.06     # cooler echo, upper left
    vig = np.clip(((x / cv.aspect - 0.5) ** 2 + (y - 0.5) ** 2) * 1.6, 0, 1)[..., None]
    img = img * (1 - 0.30 * vig)
    # a hairline near the bottom and a very small Vortex mark in the middle of it
    line = np.clip(1 - np.abs(y - 0.925) / (1.2 / 1080), 0, 1) * np.clip(1 - np.abs(x / cv.aspect - 0.5) / 0.42, 0, 1) ** 0.6
    img = img + (line * 0.10)[..., None] * p["text"]
    mx, my = x - 0.5 * cv.aspect, y - 0.925
    for r, ang in [(0.020, 0.0), (0.014, 0.26), (0.008, 0.52)]:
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
    ap.add_argument("--quality", type=int, default=80)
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
