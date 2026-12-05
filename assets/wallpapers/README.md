# Bundled wallpapers

Seven themes (Wernix, Multani, Foundry, Nightshade, Jamun, Graphite, Verdigris), five styles each, 3840x2160 JPEG:

| Style | Files | Look |
|---|---|---|
| aurora | `aurora.jpg` | Ribbons of light along the lower part, dark only (light would need a different recipe than glowing ribbons) |
| hexagon | `hexagon-dark.jpg`, `hexagon-light.jpg` | The Wernix logo itself (three outlined hexagons and a solid core, the exact polygons of `assets/logo/wernix-logo.svg`) on the right third |
| waves | `waves-dark.jpg`, `waves-light.jpg` | Flowing ribbons across the lower half |
| shapes | `shapes-dark.jpg`, `shapes-light.jpg` | Overlapping rounded shapes with soft shadows |
| glass | `glass-dark.jpg`, `glass-light.jpg` | Frosted glass panes with refraction, bright edges and soft caustics |

Everything is drawn by `generate.py` (numpy, scipy, Pillow) from the Colour System 7 palettes in `docs/design/wernix-colors.css` (dark pictures start from the Deep surfaces, near-black with a hint of the theme colour, never pure black), so the pictures are original and
reproducible. They are GPL-3.0-only like the rest of the repository. In the pickers only the variant that matches the
current theme mode (dark or light) is listed, and switching the mode swaps a bundled `-dark`/`-light` wallpaper for its twin.

**Tinted.** The Tinted dark variant (an Easter egg in Theme Center, see `docs/themes.md`) uses the `-dark` pictures: near-black pictures sit fine on the lifted surfaces, and `-tinted` twins would add about 10 MB (the folder is 19 MB). `python3 assets/wallpapers/generate.py --tinted` draws them (`<style>-tinted.jpg`) if you want to experiment; the shell has no swap for them, so they are not shipped.

## Design principles

These come from how the big desktops make their defaults (KDE Plasma's wallpaper guidelines, the GNOME HIG, macOS, Windows 11):

- **Functional art.** A wallpaper sits behind icons, windows and a clock. Big simple shapes beat fine detail, which fights labels.
- **One or two hues**, a third only as a sparing accent (Foundry's hazard yellow). Matte surfaces, no plastic highlights, no text or logos.
- **Open space.** The top third and the top-left stay calm; the main form sits low or to one side. The lock clock sits in the
  upper middle, so nothing busy is placed there.
- **Survives cropping.** Desktops scale with "zoom" (centre crop), so only the centre is guaranteed: forms are kept inside
  the middle 16:9 and never depend on the edges. The lock screen blurs the picture, so each one is also checked blurred:
  the main shape must still read as a shape.
- **Dark and light as a pair**, both given the same care. The dark ones are deep but never crushed black, the light ones are
  not blinding.
- **Real shading** for the 3D styles: normals from signed distance fields, soft half-Lambert light, rim light and drop
  shadows; the glass panes refract and blur what is behind them, all in numpy and scipy.
- **No banding.** Everything is computed in float and quantised once with dither plus a little grain, and saved as 4:4:4 JPEG
  so the grain survives compression.
- **Original work.** Nothing is copied or traced from Apple, Microsoft, KDE or GNOME images; only the principles above are used.
