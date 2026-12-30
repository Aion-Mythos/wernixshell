# Bundled wallpapers

None ship at the moment; new ones are to be made.

The shell picks up pictures (`.jpg`, `.png`, `.webp`) put here as `<theme>/<name>.jpg`, where `<theme>` is `wernix`,
`multani`, `foundry`, `nightshade`, `jamun`, `graphite` or `verdigris`:

- `<name>-dark.jpg` and `<name>-light.jpg` are a pair: only the one that matches the theme mode is listed, and switching
  the mode swaps them. A name without either ending is always listed.
- Switching between those themes moves a bundled wallpaper to the picture of the same name in the other folder.

`generate.py` (numpy, scipy, Pillow) drew the earlier set and still can: it is not run by anything.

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
