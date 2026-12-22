"""Reads docs/design/wernix-colors.css and resolves it the way a browser would, for one <html> state.

Stdlib only. This is the bridge between the colour system (a CSS file) and everything in the shell that needs plain
hex values: build_native.py (theme JSON), export_tokens.py (wernix-tokens.json) and assets/wallpapers/generate.py.

    from wernix_css import Css
    css = Css.load()
    t = css.resolve(palette="verdigris", theme="dark", variant="tinted")   # {"surface-selected": "#0a3637", ...}

Supported CSS (all the file uses): custom properties, var(--x), #hex, rgba(), color-mix(in oklab|srgb, A p%, B),
and selectors made of :root, [attr="v"], [attr] and :not(...) of those. Specificity and source order decide, like CSS.
"""
import math
import re
from pathlib import Path

CSS_PATH = Path(__file__).resolve().parent.parent.parent / "docs/design/wernix-colors.css"
PALETTES = ("wernix", "verdigris", "multani", "foundry", "nightshade", "jamun", "graphite")


# ---- colour maths (sRGB <-> OKLab, Bjorn Ottosson's matrices) ----
def _lin(c): c /= 255; return c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4
def _gam(c): c = 12.92 * c if c <= 0.0031308 else 1.055 * c ** (1 / 2.4) - 0.055; return max(0.0, min(1.0, c)) * 255


def rgb_to_oklab(r, g, b):
    r, g, b = _lin(r), _lin(g), _lin(b)
    l = (0.4122214708 * r + 0.5363325363 * g + 0.0514459929 * b) ** (1 / 3)
    m = (0.2119034982 * r + 0.6806995451 * g + 0.1073969566 * b) ** (1 / 3)
    s = (0.0883024619 * r + 0.2817188376 * g + 0.6299787005 * b) ** (1 / 3)
    return (0.2104542553 * l + 0.7936177850 * m - 0.0040720468 * s,
            1.9779984951 * l - 2.4285922050 * m + 0.4505937099 * s,
            0.0259040371 * l + 0.7827717662 * m - 0.8086757660 * s)


def oklab_to_rgb(L, a, b):
    l = (L + 0.3963377774 * a + 0.2158037573 * b) ** 3
    m = (L - 0.1055613458 * a - 0.0638541728 * b) ** 3
    s = (L - 0.0894841775 * a - 1.2914855480 * b) ** 3
    return (_gam(4.0767416621 * l - 3.3077115913 * m + 0.2309699292 * s),
            _gam(-1.2684380046 * l + 2.6097574011 * m - 0.3413193965 * s),
            _gam(-0.0041960863 * l - 0.7034186147 * m + 1.7076147010 * s))


def hex_to_rgb(x):
    x = x.lstrip("#")
    return tuple(int(x[i:i + 2], 16) for i in (0, 2, 4))


def rgb_to_hex(rgb): return "#" + "".join(f"{round(max(0, min(255, v))):02x}" for v in rgb)


def luminance(hexc):
    r, g, b = (_lin(v) for v in hex_to_rgb(hexc))
    return 0.2126 * r + 0.7152 * g + 0.0722 * b


def contrast(a, b):
    la, lb = luminance(a), luminance(b)
    hi, lo = max(la, lb), min(la, lb)
    return (hi + 0.05) / (lo + 0.05)


# ---- values: (r, g, b, a) with r,g,b in 0..255 ----
def _parse_color(s):
    s = s.strip()
    if s == "transparent": return (0.0, 0.0, 0.0, 0.0)
    if s.startswith("#"):
        if len(s) == 4: s = "#" + "".join(ch * 2 for ch in s[1:])
        return (*map(float, hex_to_rgb(s)), 1.0)
    m = re.fullmatch(r"rgba?\(\s*([\d.]+)\s*,\s*([\d.]+)\s*,\s*([\d.]+)\s*(?:,\s*([\d.]+)\s*)?\)", s)
    if m: return (float(m[1]), float(m[2]), float(m[3]), float(m[4]) if m[4] else 1.0)
    raise ValueError("unsupported colour: " + s)


def _split_args(s):
    out, depth, cur = [], 0, ""
    for ch in s:
        if ch == "(": depth += 1
        if ch == ")": depth -= 1
        if ch == "," and depth == 0: out.append(cur.strip()); cur = ""
        else: cur += ch
    out.append(cur.strip())
    return out


def _mix(space, c1, p1, c2, p2):
    """CSS color-mix for opaque or transparent colours (premultiplied, like the spec)."""
    t = p2 / (p1 + p2)
    a = c1[3] * (1 - t) + c2[3] * t
    if a == 0: return (0.0, 0.0, 0.0, 0.0)
    def prem(c): return tuple(v * c[3] for v in c[:3])
    if space == "oklab":
        v1 = [x * c1[3] for x in rgb_to_oklab(*c1[:3])]; v2 = [x * c2[3] for x in rgb_to_oklab(*c2[:3])]
        lab = [(x * (1 - t) + y * t) / a for x, y in zip(v1, v2)]
        return (*oklab_to_rgb(*lab), a)
    if space == "srgb":
        p, q = prem(c1), prem(c2)
        return (*[(x * (1 - t) + y * t) / a for x, y in zip(p, q)], a)
    raise ValueError("color-mix space " + space)


# ---- selectors ----
def _parse_compound(sel):
    """':root:not([data-palette])[data-variant="tinted"]' -> list of (negated, attr, value|None) and a specificity."""
    conds, spec, rest = [], 0, sel.strip()
    while rest:
        m = re.match(r':not\(\s*\[([a-z-]+)(?:="([^"]*)")?\]\s*\)', rest)
        if m: conds.append((True, m[1], m[2])); spec += 1; rest = rest[m.end():]; continue
        m = re.match(r'\[([a-z-]+)(?:="([^"]*)")?\]', rest)
        if m: conds.append((False, m[1], m[2])); spec += 1; rest = rest[m.end():]; continue
        if rest.startswith(":root"): spec += 1; rest = rest[5:]; continue
        raise ValueError("unsupported selector: " + sel)
    return conds, spec


def _matches(conds, attrs):
    for neg, k, v in conds:
        has = k in attrs and (v is None or attrs[k] == v)
        if has == neg: return False
    return True


class Css:
    def __init__(self, text):
        self.rules = []                     # (conds, specificity, order, {prop: value}, selector text)
        text = re.sub(r"/\*.*?\*/", "", text, flags=re.S)
        order = 0
        for m in re.finditer(r"([^{}]+)\{([^{}]*)\}", text):
            decls = {}
            for d in m[2].split(";"):
                if ":" in d:
                    k, v = d.split(":", 1)
                    decls[k.strip()] = " ".join(v.split())
            for sel in m[1].split(","):
                conds, spec = _parse_compound(sel)
                self.rules.append((conds, spec, order, decls, " ".join(sel.split())))
                order += 1

    @classmethod
    def load(cls, path=CSS_PATH): return cls(Path(path).read_text())

    def cascade(self, palette=None, theme=None, variant=None):
        """Winning raw declaration of every property for <html data-palette data-theme data-variant>."""
        attrs = {k: v for k, v in (("data-palette", palette), ("data-theme", theme), ("data-variant", variant)) if v}
        win = {}
        for conds, spec, order, decls, _ in self.rules:
            if not _matches(conds, attrs): continue
            for k, v in decls.items():
                if k not in win or (spec, order) >= win[k][0]: win[k] = ((spec, order), v)
        return {k: v for k, (_, v) in win.items()}

    def resolve(self, palette=None, theme="dark", variant=None, raw=False, drop=()):
        """Every custom property as '#rrggbb' (or 'rgba(r,g,b,a)' when translucent). `drop` lists rule selectors to ignore (tests)."""
        saved = self.rules
        if drop: self.rules = [r for r in self.rules if r[4] not in drop]
        try: win = self.cascade(palette, theme, variant)
        finally: self.rules = saved
        cache = {}

        def ev(v, depth=0):
            if depth > 20: raise RuntimeError("var loop: " + v)
            v = v.strip()
            m = re.fullmatch(r"var\(\s*(--[a-z0-9-]+)\s*\)", v)
            if m:
                if m[1] not in cache: cache[m[1]] = ev(win[m[1]], depth + 1)
                return cache[m[1]]
            m = re.fullmatch(r"color-mix\(\s*in\s+(\w+)\s*,(.*)\)", v)
            if m:
                parts = []
                for a in _split_args(m[2]):
                    pm = re.fullmatch(r"(.*?)\s+([\d.]+)%", a)
                    parts.append((ev(pm[1], depth + 1), float(pm[2])) if pm else (ev(a, depth + 1), None))
                (c1, p1), (c2, p2) = parts
                if p1 is None and p2 is None: p1 = p2 = 50.0
                elif p1 is None: p1 = 100 - p2
                elif p2 is None: p2 = 100 - p1
                return _mix(m[1], c1, p1, c2, p2)
            return _parse_color(v)

        out = {}
        for k, v in win.items():
            if not k.startswith("--"): continue
            if v in ("dark", "light"): continue
            c = ev(v)
            if k not in cache: cache[k] = c
            out[k[2:]] = c
        if raw: return out
        return {k: (rgb_to_hex(c[:3]) if c[3] >= 0.9995 else "rgba(%d,%d,%d,%s)" % (*(round(x) for x in c[:3]), f"{c[3]:.2f}".rstrip("0").rstrip("."))) for k, c in out.items()}
