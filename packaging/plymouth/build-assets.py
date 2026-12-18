#!/usr/bin/env python3
"""Draws the Plymouth theme's images from the logo geometry (the same polygons as assets/logo/wernix-logo.svg).
Run it from anywhere: python3 packaging/plymouth/build-assets.py  (needs rsvg-convert and Pillow)."""
import os, subprocess, pathlib
from PIL import Image, ImageDraw, ImageFont

out = pathlib.Path(__file__).parent / "wernix"
RING, ACCENT = "#E6EAED", "#9EB9CB"
RINGS = [
    [(0, -100), (86.6, -50), (86.6, 50), (0, 100), (-86.6, 50), (-86.6, -50)],
    [(12.16, -68.94), (65.78, -23.94), (53.62, 45), (-12.16, 68.94), (-65.78, 23.94), (-53.62, -45)],
    [(15.05, -41.35), (43.33, -7.64), (28.28, 33.71), (-15.05, 41.35), (-43.33, 7.64), (-28.28, -33.71)],
]
CORE = [(12, -20.78), (24, 0), (12, 20.78), (-12, 20.78), (-24, 0), (-12, -20.78)]

def png(name, body, px=256):
    # Square canvas centred on the mark's centre, so every layer rotates about the same point.
    svg = f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="-114 -114 228 228" width="{px}" height="{px}">{body}</svg>'
    subprocess.run(["rsvg-convert", "-o", str(out / name)], input=svg.encode(), check=True)

def poly(pts, **kw):
    a = " ".join(f'{k.replace("_", "-")}="{v}"' for k, v in kw.items())
    return f'<polygon points="{" ".join(f"{x},{y}" for x, y in pts)}" {a} stroke-linejoin="round"/>'

for i, r in enumerate(RINGS, 1):
    png(f"ring{i}.png", poly(r, fill="none", stroke=RING, stroke_width=10))
png("core.png", poly(CORE, fill=ACCENT, stroke=ACCENT, stroke_width=2))

# One white pixel, scaled by the script into the progress bar.
Image.new("RGBA", (1, 1), (255, 255, 255, 255)).save(out / "px.png")

# A plain Wernix Deep tile for the background; install-boot-themes.sh swaps in your blurred wallpaper.
Image.new("RGB", (2, 2), (10, 15, 18)).save(out / "bg.png")

# The wordmark: spaced capitals under the mark.
font = next((p for p in ["/usr/share/fonts/noto/NotoSans-Medium.ttf", "/usr/share/fonts/TTF/DejaVuSans.ttf"] if os.path.exists(p)), None)
f = ImageFont.truetype(font, 26)
text, gap = "WERNIX  OS", 11
w = sum(f.getlength(c) + gap for c in text) - gap
img = Image.new("RGBA", (int(w) + 8, 44), (0, 0, 0, 0))
d, x = ImageDraw.Draw(img), 4
for c in text:
    d.text((x, 4), c, font=f, fill=(230, 234, 237, 255)); x += f.getlength(c) + gap
img.save(out / "wordmark.png")
print("wrote", sorted(p.name for p in out.glob("*.png")))
