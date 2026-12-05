# Bundled wallpapers

Seven themes (Wernix, Multani, Foundry, Nightshade, Jamun, Graphite, Verdigris), six styles each, 3840x2160 JPEG:

| Style | Files | Look |
|---|---|---|
| aurora | `aurora.jpg` | Ribbons of light along the lower part, dark only |
| hexagon | `hexagon.jpg` | Nested hexagons twisting inward like the Vortex logo, dark only |
| bloom | `bloom-dark.jpg`, `bloom-light.jpg` | One folded, twisted six-fold form, glowing from inside |
| dunes | `dunes-dark.jpg`, `dunes-light.jpg` | Layered hills, a low sun, soft rays |
| waves | `waves-dark.jpg`, `waves-light.jpg` | Flowing ribbons across the lower half |
| shapes | `shapes-dark.jpg`, `shapes-light.jpg` | Overlapping rounded shapes with soft shadows |

Everything is drawn by `generate.py` (numpy, scipy, Pillow) from the theme palettes, so the pictures are original and
reproducible. They are GPL-3.0-only like the rest of the repository. In the pickers only the variant that matches the
current theme mode (dark or light) is listed, and switching the mode swaps a bundled `-dark`/`-light` wallpaper for its twin.

## Design principles

These come from how the big desktops make their defaults (KDE Plasma's wallpaper guidelines, the GNOME HIG, macOS, Windows 11):

- **Functional art.** A wallpaper sits behind icons, windows and a clock. Big simple shapes beat fine detail, which fights labels.
- **One or two hues**, a third only as a sparing accent (Foundry's molten orange). Matte surfaces, no plastic highlights, no text or logos.
- **Open space.** The top third and the top-left stay calm; the main form sits low or to one side. The lock clock sits in the
  upper middle, so nothing busy is placed there.
- **Survives cropping.** Desktops scale with "zoom" (centre crop), so only the centre is guaranteed: forms are kept inside
  the middle 16:9 and never depend on the edges. The lock screen blurs the picture, so each one is also checked blurred:
  the main shape must still read as a shape.
- **Dark and light as a pair**, both given the same care. The dark ones are deep but never crushed black, the light ones are
  not blinding.
- **Real shading** for the 3D styles: normals from height fields and signed distance fields, soft half-Lambert light,
  ambient occlusion, rim light and an inner glow, all in numpy.
- **No banding.** Everything is computed in float and quantised once with dither plus a little grain, and saved as 4:4:4 JPEG
  so the grain survives compression.
- **Original work.** Nothing is copied or traced from Apple, Microsoft, KDE or GNOME images; only the principles above are used.
