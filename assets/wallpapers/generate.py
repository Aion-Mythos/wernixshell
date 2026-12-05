#!/usr/bin/env python3
"""Wernix Shell wallpapers: six styles for each theme, drawn from palettes, 3840 x 2160.

    python3 assets/wallpapers/generate.py                      # everything (needs numpy, scipy and Pillow)
    python3 assets/wallpapers/generate.py --theme wernix --style aurora
    python3 assets/wallpapers/generate.py --size 1920x1080     # quick test render
    python3 assets/wallpapers/generate.py --format png         # lossless (large files, see below)

Output: assets/wallpapers/<theme>/<style>.<jpg|png|webp> for aurora and hexagon (dark only),
        and <style>-dark / <style>-light for bloom, dunes, waves and shapes.

Styles
    aurora    soft ribbons of light along the lower part of the screen
    hexagon   nested hexagons twisting inward like the Vortex logo, off to one side
    bloom     one folded, twisted six-fold form (the Vortex as fabric), low right, glowing from inside
    dunes     layered smooth hills with atmospheric depth, a low sun and soft rays
    waves     flowing ribbons across the lower half, lit softly from the upper left
    shapes    large overlapping rounded shapes with soft shadows, two hues and an accent

Design rules (from looking at how macOS, iOS, Pixel and GNOME wallpapers work behind a clock):
    * a calm area where the clock sits: every style multiplies its detail by a "calm" mask around the upper middle of
      the screen, so a clock there never fights a pattern (the lock screen also dims and blurs on top);
    * low contrast overall: the brightest feature stays well under the text colour, so white text keeps its contrast;
    * no banding: dark smooth gradients show steps in 8 bits, so everything is computed in float and quantised once
      with triangular dither plus a little grain (about one level), which breaks the steps up;
    * colours come from the theme palette only (data/themes/<theme>/dark.json, or the palettes below).

Format: lossless PNG with grain is 15-25 MB per picture (about 500 MB for all 28), so JPEG quality 80 (85 for the v3 styles), 4:4:4, is the
default (about 2-3 MB each). Use --format png when you want the lossless files.

Themes: "wernix" reads data/themes/wernixos/dark.json (and cools its near-black slightly, to the chilly side of the brand
palette), "verdigris" is the brand primary scale from docs/design/wernix-tokens.json. multani, foundry, nightshade,
jamun and graphite have no theme folder in data/themes yet: their palettes are defined here (PALETTES), named for what
they evoke, so the pictures exist when the themes do.
"""
import argparse, json, pathlib, sys
import numpy as np
from PIL import Image
from scipy.ndimage import gaussian_filter

HERE = pathlib.Path(__file__).resolve().parent
ROOT = HERE.parent.parent
V2 = ["aurora", "hexagon"]                                   # dark only, drawn at full size
V3 = ["bloom", "dunes", "waves", "shapes"]                    # dark and light, drawn at half size
STYLES = V2 + V3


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


# ----------------------------------------------------------------------------------------------------------------------
# v3 "OS-grade" styles. Each exists as a dark and a light variant, is computed at half size (1920x1080) because every
# feature is large and soft, then enlarged to 3840x2160 and dithered. Shading is real: height fields and signed
# distance fields give normals, which feed a soft half-Lambert light, ambient occlusion, rim light and inner glow.
WHITE = np.ones(3, np.float32)
LIGHT_DIR = np.array([-0.45, -0.55, 0.70], np.float32); LIGHT_DIR /= np.linalg.norm(LIGHT_DIR)


def blur(a, sigma):
    return gaussian_filter(a, sigma, mode="nearest")


def tones(p, mode):
    """Colours for one theme and one variant. sky_*: background; dk/mid/lt: the ramp forms are shaded with."""
    a1, a2, a3 = p["accent"], p["accent2"], p["accent3"]
    if mode == "dark":
        return dict(sky_top=mix(p["bg"], p["surface"], 0.45) * 1.15, sky_bot=mix(p["surface"], a2, 0.32) * 0.95,
                    dk=mix(p["bg"], a2, 0.22), mid=mix(a2, a1, 0.35) * 0.80, lt=mix(a1, a3, 0.40) * 0.90,
                    glow=a1, spark=p["hot"], shadow=p["bg"] * 0.4, gain=1.0, sh=0.55)
    return dict(sky_top=mix(WHITE, a3, 0.30) * 0.90, sky_bot=mix(WHITE, a1, 0.24) * 0.86,
                dk=a2 * 0.72, mid=mix(a2, a1, 0.5) * 0.96, lt=mix(a3, WHITE, 0.55),
                glow=mix(a3, WHITE, 0.4), spark=p["hot"], shadow=mix(a2, p["bg"], 0.6) * 0.5, gain=0.97, sh=0.30)


def sky(cv, t, top=0.0, bottom=1.0):
    f = np.clip((cv.y - top) / (bottom - top), 0, 1)[..., None]
    f = f * f * (3 - 2 * f)
    return mix(t["sky_top"], t["sky_bot"], f)


def over(img, col, cover):
    return img * (1 - cover[..., None]) + col * cover[..., None]


def shift(a, dx, dy):
    """a moved by (dx, dy) pixels, filled with zeros: nothing wraps around the frame (np.roll would carry the bottom edge to the top)."""
    out = np.zeros_like(a)
    h, w = a.shape
    out[max(dy, 0):h + min(dy, 0), max(dx, 0):w + min(dx, 0)] = a[max(-dy, 0):h + min(-dy, 0), max(-dx, 0):w + min(-dx, 0)]
    return out


def drop_shadow(img, cover, t, dx, dy, sigma, strength):
    """Darkens img under a blurred, shifted copy of cover. dx, dy in pixels."""
    sh = blur(shift(cover, int(dx), int(dy)), sigma)
    return img * (1 - (strength * t["sh"] / 0.55 * sh)[..., None]) + (t["shadow"] * strength * 0.25 * sh[..., None])


def aa(cv, px=1.3):
    return px / cv.h


def ao_from_height(z, strength, sigma):
    return np.clip(1 - strength * (blur(z, sigma) - z), 0.30, 1.0)


def shade(cv, n, t, dkc, mdc, ltc):
    """Half-Lambert ramp colour for unit normals n (h, w, 3)."""
    d = np.clip(0.5 + 0.5 * (n @ LIGHT_DIR), 0, 1)
    k = np.clip((d - 0.30) / 0.62, 0, 1); k = k * k * (3 - 2 * k)
    lo = mix(dkc, mdc, np.clip(k * 2, 0, 1)[..., None]); hi = mix(mdc, ltc, np.clip(k * 2 - 1, 0, 1)[..., None])
    return np.where((k < 0.5)[..., None], lo, hi)


def bloom(cv, p, mode, rng):
    """One folded, twisted, six-fold form (the Vortex, as a flower of fabric), low right, glowing from inside."""
    t = tones(p, mode)
    img = sky(cv, t, 0.0, 1.1)
    cx, cy, R0 = 0.67 * cv.aspect, 0.55, 0.39
    dx, dy = cv.x - cx, cv.y - cy
    r = np.hypot(dx, dy); th = np.arctan2(dy, dx)
    img = img + np.exp(-(r / (R0 * 1.5)) ** 2)[..., None] * t["glow"] * (0.16 if mode == "dark" else 0.10)
    layers = [(1.00, 0.0, 0.0), (0.78, 0.55, 0.3), (0.56, 1.1, 0.6), (0.36, 1.7, 0.9)]
    for k, (sc, ph, tint) in enumerate(layers):
        u = 0.5 + 0.5 * np.cos(6 * th + ph + 3.2 * (r / R0))                          # six petals, twisting outward
        Rk = R0 * sc * (0.60 + 0.40 * u ** 0.9)
        tt = np.clip(r / Rk, 0, 1.2)
        cover = np.clip((Rk - r) / aa(cv, 1.6) + 0.5, 0, 1)
        tc = np.clip(tt, 0, 1)
        z = 0.13 * sc * (0.30 + 0.70 * u) * np.clip(np.sin(np.pi * tc ** 0.8), 0, 1) ** 1.1
        gy, gx = np.gradient(z, 1.0 / cv.h)
        n = np.stack([-gx * 1.15, -gy * 1.15, np.ones_like(z)], -1); n /= np.linalg.norm(n, axis=-1, keepdims=True)
        col = shade(cv, n, t, t["dk"], mix(t["mid"], t["dk"], 0.10 * k), mix(t["lt"], t["mid"], 0.07 * k))
        ao = ao_from_height(z * cover, 11.0, 0.016 * cv.h)[..., None]
        col = col * ao * (0.68 if mode == "dark" else 0.93)
        rim = (np.clip(1 - n[..., 2], 0, 1) ** 1.6 * np.clip(-(gx * LIGHT_DIR[0] + gy * LIGHT_DIR[1]) * 2, 0, 1))[..., None]
        col = col + rim * t["lt"] * 0.35
        col = col + ((1 - tc) ** 2.2 * u * 0.55)[..., None] * t["glow"] * (0.45 if mode == "dark" else 0.30)     # glow from within
        img = drop_shadow(img, cover, t, 0.008 * cv.h, 0.014 * cv.h, 0.014 * cv.h, 0.9)
        img = over(img, col, cover)
    img = img + np.exp(-(r / (0.07 * R0 * 3)) ** 2)[..., None] * t["glow"] * 0.55
    return img


def ridge_curve(rng, xs, base, amp, waves=3, slope=0.0):
    y = np.zeros_like(xs)
    for j in range(waves):
        f = (0.55 + 0.75 * j) * (0.8 + 0.4 * rng.random())
        y += np.sin(2 * np.pi * (f * xs + rng.random())) * amp / (1 + 0.8 * j)
    return base - y + slope * (xs - 0.5)


def dunes(cv, p, mode, rng):
    """Layered hills with atmospheric depth, a low sun and soft light rays; calm sky above."""
    t = tones(p, mode)
    img = sky(cv, t, 0.0, 0.62)
    sx, sy = (0.64 + 0.10 * (rng.random() - 0.5)) * cv.aspect, 0.55
    d = np.hypot(cv.x - sx, (cv.y - sy) * 1.25)
    gl = (0.55 if mode == "dark" else 0.35)
    img = img + np.exp(-(d / 0.34) ** 2)[..., None] * t["glow"] * gl * 0.45 + np.exp(-(d / 0.09) ** 2)[..., None] * mix(t["glow"], WHITE, 0.4) * gl * 0.35
    ang = np.arctan2(cv.x - sx, sy - cv.y + 1e-3)
    rays = (0.5 + 0.5 * np.sin(ang * 11 + 3 * smooth_field(rng, cv.w, cv.h, 3))) ** 3
    img = img + (rays * np.exp(-d / 0.55) * np.clip((sy + 0.15 - cv.y) * 3, 0, 1))[..., None] * t["glow"] * (0.10 if mode == "dark" else 0.07)
    xs = cv.x / cv.aspect
    n = 5
    for k in range(n):
        f = k / (n - 1)
        yk = ridge_curve(rng, xs[0], 0.60 + 0.085 * k, 0.020 + 0.016 * k, 3, slope=(0.05 if k % 2 else -0.05))[None, :]
        slope = np.gradient(yk, 1.0 / cv.h, axis=1)
        cover = np.clip((cv.y - yk) / aa(cv, 1.8) + 0.5, 0, 1)
        haze = mix(t["sky_bot"], t["glow"], 0.12)
        top = mix(haze, t["mid"], f ** 0.9 * 0.85 + 0.05); bot = mix(top, t["dk"], 0.55 + 0.35 * f)
        v = np.clip((cv.y - yk) / (0.24 - 0.05 * f), 0, 1)[..., None]
        col = mix(top, bot, v * v * (3 - 2 * v))
        lit = np.tanh(slope * 7.0)[..., None]                                          # the slope toward the sun catches light
        col = col * (1 + 0.28 * lit * (1.0 - 0.4 * f)) + np.exp(-((cv.y - yk) / 0.0035) ** 2)[..., None] * t["glow"] * (0.22 - 0.12 * f)
        img = over(img, col, cover)
    vig = np.clip(((xs - 0.5) ** 2 + (cv.y - 0.5) ** 2) * 1.2, 0, 1)[..., None]
    return img * (1 - 0.18 * vig)


def waves(cv, p, mode, rng):
    """Flowing, twisting ribbons crossing the lower half, lit softly from the upper left; the top third stays open."""
    t = tones(p, mode)
    img = sky(cv, t, 0.0, 1.0)
    img = img + np.exp(-(((cv.x - 0.30 * cv.aspect) / 0.9) ** 2 + ((cv.y - 0.95) / 0.35) ** 2))[..., None] * t["glow"] * (0.12 if mode == "dark" else 0.08)
    xs = cv.x / cv.aspect
    # base y, amplitude, slope, ribbon half width, twist count, colour index, phase
    spec = [(0.90, 0.060, -0.26, 0.15, 0.7, 0, 0.3), (1.02, 0.050, -0.14, 0.16, 0.5, 1, 1.9),
            (0.76, 0.055, -0.34, 0.095, 0.9, 2, 4.0), (0.62, 0.040, -0.38, 0.045, 1.2, 3, 5.2)]
    ramps = [(t["dk"], t["mid"], t["lt"]), (mix(t["dk"], t["mid"], 0.3), t["lt"], mix(t["lt"], WHITE, 0.25)),
             (t["dk"], mix(t["mid"], t["lt"], 0.3), t["lt"]), (t["dk"] * 0.8, t["spark"] * 0.55 + t["mid"] * 0.3, mix(t["spark"], t["lt"], 0.45))]
    for (base, amp, sl, w0, tw, ci, ph) in spec:
        yc = base + amp * np.sin(2 * np.pi * (0.55 * xs + ph)) + 0.5 * amp * np.sin(2 * np.pi * (1.3 * xs + 2 * ph)) + sl * (xs - 0.5)
        yc = yc[0][None, :] if yc.ndim == 2 else yc[None, :]
        c = np.cos(2 * np.pi * (tw * xs[0] * 0.5 + ph))[None, :]
        w = w0 * (0.55 + 0.45 * np.abs(c)); face = c
        v = (cv.y - yc) / np.maximum(w, 1e-3)
        cover = np.clip((1 - np.abs(v)) * np.maximum(w, 1e-3) / aa(cv, 1.6) + 0.5, 0, 1)
        vv = np.clip(v, -1, 1)
        nz = np.sqrt(np.clip(1 - vv * vv, 0, 1))
        dyc = np.gradient(yc, 1.0 / cv.h, axis=1)
        n = np.stack([-dyc * nz * 0.6, vv * face, nz], -1); n /= np.linalg.norm(n, axis=-1, keepdims=True) + 1e-6
        col = shade(cv, n, t, *ramps[ci])
        col = col * (0.84 + 0.16 * face)[..., None] * (0.72 + 0.28 * nz)[..., None]
        col = col + (np.clip(1 - nz, 0, 1) ** 2.2 * 0.18)[..., None] * ramps[ci][2]
        img = drop_shadow(img, cover, t, 0.006 * cv.h, 0.030 * cv.h, 0.026 * cv.h, 0.9)
        img = over(img, col, cover)
    return img


def sd_round_box(x, y, hx, hy, r):
    qx, qy = np.abs(x) - hx + r, np.abs(y) - hy + r
    return np.hypot(np.maximum(qx, 0), np.maximum(qy, 0)) + np.minimum(np.maximum(qx, qy), 0) - r


def shapes(cv, p, mode, rng):
    """Large overlapping rounded shapes (pills, a rounded hexagon, a disc, an arc) with soft shadows; matte, two hues and an accent."""
    t = tones(p, mode)
    img = sky(cv, t, 0.0, 1.0)
    A = cv.aspect
    def rot(cx, cy, ang):
        c, s = np.cos(ang), np.sin(ang); x, y = cv.x - cx * A, cv.y - cy
        return x * c + y * s, -x * s + y * c
    ramp_a = (t["dk"], t["mid"]); ramp_b = (mix(t["dk"], t["mid"], 0.4), t["lt"]); ramp_c = (t["mid"] * 0.9, t["spark"] * 0.6 + t["lt"] * 0.4)
    v = int(rng.integers(0, 3)); j = lambda: 0.03 * (rng.random() - 0.5)                                        # a layout per theme, nudged
    disc = [(0.90, 0.78, 0.52), (0.10, 0.80, 0.50), (0.84, 0.86, 0.46)][v]
    pill = [(0.46, 1.02, -0.30), (0.60, 1.02, 0.30), (0.40, 1.00, -0.18)][v]
    hexa = [(0.70, 0.66), (0.30, 0.68), (0.62, 0.58)][v]
    ball = [(0.14, 0.90, 0.20), (0.90, 0.92, 0.19), (0.94, 0.55, 0.15)][v]
    items = []
    x, y = rot(disc[0] + j(), disc[1] + j(), 0.0); items.append((np.hypot(x, y) - disc[2], ramp_a))                 # big disc, bleeds off a side
    x, y = rot(pill[0] + j(), pill[1], pill[2]); items.append((sd_round_box(x, y, 0.70, 0.150, 0.150), ramp_b))     # long pill along the bottom
    x, y = rot(hexa[0] + j(), hexa[1] + j(), 0.0); items.append((hex_sdf(x, y, 0.2) * 0.866 - 0.150, ramp_c))      # rounded hexagon, the accent
    x, y = rot(ball[0], ball[1], 0.0); items.append((np.hypot(x, y) - ball[2], ramp_a))
    px = 1.0 / cv.h
    for i, (d, (c_lo, c_hi)) in enumerate(items):
        if i == 2: d = d - 0.050                                                    # round the hexagon's corners
        gy, gx = np.gradient(d, px)
        cover = np.clip(0.5 - d / aa(cv, 1.5), 0, 1)
        grad = np.clip(cv.x / A * -0.35 + cv.y * 0.65 + 0.2, 0, 1)[..., None]
        col = mix(c_hi, c_lo, grad)
        edge = np.exp(-np.maximum(-d, 0) / 0.022) * np.clip(-(gx * LIGHT_DIR[0] + gy * LIGHT_DIR[1]) * 1.6, 0, 1)      # light catching the lit edge
        col = col + edge[..., None] * t["lt"] * 0.22
        img = drop_shadow(img, cover, t, 0.010 * cv.h, 0.026 * cv.h, 0.024 * cv.h, 0.95)
        img = over(img, col, cover)
    return img


RENDER = {"aurora": aurora, "hexagon": hexagon}
RENDER3 = {"bloom": bloom, "dunes": dunes, "waves": waves, "shapes": shapes}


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


def upscale(img, w, h):
    """Smooth enlargement of a float RGB picture (everything in v3 pictures is soft, so bicubic is enough)."""
    chans = [np.asarray(Image.fromarray(np.ascontiguousarray(img[..., c]), "F").resize((w, h), Image.BICUBIC)) for c in range(3)]
    return np.stack(chans, -1)


def save(im, dest, fmt, quality, subsampling):
    if fmt == "png": im.save(dest, optimize=True)
    elif fmt == "webp": im.save(dest, quality=quality, method=6)
    else: im.save(dest, quality=quality, subsampling=subsampling, optimize=True, progressive=True)
    print(f"{dest.parent.name}/{dest.name}  {dest.stat().st_size / 1e6:.2f} MB", flush=True)


def main():
    ap = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    ap.add_argument("--theme", choices=list(LABELS) + ["all"], default="all")
    ap.add_argument("--style", choices=STYLES + ["all"], default="all")
    ap.add_argument("--mode", choices=["dark", "light", "both"], default="both", help="v3 styles only")
    ap.add_argument("--size", default="3840x2160")
    ap.add_argument("--format", choices=["jpg", "png", "webp"], default="jpg")
    ap.add_argument("--quality", type=int, default=None, help="default 80 for aurora and hexagon, 85 for the v3 styles")
    ap.add_argument("--out", default=str(HERE))
    a = ap.parse_args()
    w, h = (int(v) for v in a.size.lower().split("x"))
    themes = list(LABELS) if a.theme == "all" else [a.theme]
    styles = STYLES if a.style == "all" else [a.style]
    modes = ["dark", "light"] if a.mode == "both" else [a.mode]
    cv, small = Canvas(w, h), None
    for t in themes:
        p = palette(t)
        (pathlib.Path(a.out) / t).mkdir(parents=True, exist_ok=True)
        for s in styles:
            rng = np.random.default_rng(sum(map(ord, t)) * 131 + sum(map(ord, s)) * 17)      # the same pictures every run
            if s in RENDER:
                im = finish(np.clip(RENDER[s](cv, p, rng), 0, 1), rng)
                save(im, pathlib.Path(a.out) / t / f"{s}.{a.format}", a.format, a.quality or 80, 0)
                continue
            small = small or Canvas(w // 2, h // 2)
            for m in modes:
                rng = np.random.default_rng(sum(map(ord, t)) * 131 + sum(map(ord, s)) * 17)
                img = np.clip(RENDER3[s](small, p, m, rng), 0, 1).astype(np.float32)
                im = finish(np.clip(upscale(img, w, h), 0, 1), rng, 2.2)
                save(im, pathlib.Path(a.out) / t / f"{s}-{m}.{a.format}", a.format, a.quality or 85, 0)


if __name__ == "__main__":
    sys.exit(main())
