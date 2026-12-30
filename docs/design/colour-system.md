# Wernix — Colour System 7

Seven palettes built in OKLCH, each with a light mode and a dark mode, and the dark mode in two variants: **Deep** (the default) and **Tinted**. **Wernix** is the default palette and the face of Wernix Shell: rime frost by day, steel polar night after dark, one silver accent in both.

## A. Identity

- **Neutral first.** Most of the screen is tinted near-black or frost white; colour appears only where it means something.
- **One accent per palette**, each from a real material, spread around the colour wheel so no two palettes look alike.
- **Deep dark is the default.** Near-black surfaces with only a hint of the theme colour (OKLCH L ≈ 0.16–0.21), never pure black, so elevation stays visible.
- **Tinted dark is a secret.** The same palette with lifted, clearly coloured surfaces, in the range of Catppuccin, Rosé Pine and Tokyo Night (L ≈ 0.20–0.30). It is not in any menu: see *Easter eggs* in `docs/themes.md`.
- **Status colours** sit outside each palette's accent hue and shift inside a palette when they would clash.

## B. Palettes

| Palette | Inspired by | Accent, dark | Deep background | Tinted background | Light mode |
|---|---|---|---|---|---|
| Wernix | Rime frost by day; steel polar night with the same silver after dark | `#9eb9cb` | `#0a0f12` | `#051f2d` | `#4f6f84` on `#ebf1f6` |
| Verdigris | Copper patina on aged copper and bronze | `#337774` | `#011414` | `#002323` | `#337774` on `#f2f0ec` |
| Multani | Multan blue pottery: wet cobalt glaze straight out of the kiln | `#2b5edb` | `#0a101d` | `#111c31` | `#2b5edb` on `#ecf1f9` |
| Foundry | Industrial control rooms: machine-green paint, concrete, hazard yellow | `#4f7647` | `#0b130b` | `#132013` | `#4f7647` on `#eef0f3` |
| Nightshade | Belladonna berries: glossy purple-black fruit with violet sheen | `#8241c8` | `#0f0a19` | `#1b112b` | `#8241c8` on `#f2eefc` |
| Jamun | Jamun (Java plum): purple-black skin, magenta juice stain | `#984c79` | `#190b13` | `#28111e` | `#984c79` on `#f6edf3` |
| Graphite | Pencil lead on paper: pure grey, no hue | `#6a6a6a` | `#101010` | `#1c1c1c` | `#6a6a6a` on `#f0f0f0` |

**Wernix dark** has its own surfaces (`--night-*` in the CSS): steel blue-grey, stepping lighter as they rise, with its own tinted `--night-*` set. It reads no neutral ramp, so it has no tinted neutral override. Its buttons use the same silver ramp as light mode, one step lighter (`accent-300`) with dark text.

## C. Tokens

Three layers. Build UI against layers 2 and 3 only; then every palette works unchanged.

1. **Primitives**: `accent-50…900`, `neutral-50…950`, `success|warning|error|info-100/500/900`, and four derived steps that `docs/design/derive_steps.py` computes in OKLCH and `docs/design/test_colours.py` checks: `neutral-750` (midpoint of 800 and 700: dark hover), `accent-775` (a quarter of the way from 800 to 700: selected rows in Tinted), `error-600` (one step darker than `error-500`: danger hover) and, in Tinted, `neutral-500/600` lifted like 700…950.
2. **Semantic**: `background-*`, `surface-*`, `text-*`, `border-*`, `accent-*`, status roles.
3. **Component**: `button-*`, `input-*`, `control-*`, `nav-*`, `card-*`, `dropdown-*`, `link-*`.

## D. Rules

- **Borders.** `border-subtle` and `border-default` (≈1.5:1) are decorative. Anything that marks a control uses `border-control` (≥3:1).
- **Selected state.** `surface-selected` sits visibly above `surface-default` but stays faint: 1.17–1.22:1 in light, 1.29–1.36:1 in Deep (`accent-800`; `accent-900` was only 1.04–1.08:1, close to invisible) and 1.20–1.25:1 in Tinted (`accent-775`; `accent-900` would be darker than the lifted surface, `accent-800` only 1.13–1.17:1). Always pair it with `accent-indicator` or `text-on-selected`.
- **Hover and elevation.** In dark, `surface-raised` and `surface-overlay` are `neutral-800`, so `surface-hover` is the derived `neutral-750` (Wernix keeps `--night-hover`); hover is 1.13–1.18:1 above raised. In light, `surface-default`, `raised` and `overlay` are the same `neutral-50` on purpose: cards separate from the page by `card-border` and a shadow, not by fill.
- **Danger.** `error-solid-hover` is `error-600` in both modes, white text 6.6:1 on it.
- **Status fills.** `*-bg` is the banner fill, `*-bg-subtle` a quieter fill (the 500 step mixed 14% into `surface-default` in dark, 10% in light), `*-text` body copy on a fill and `*-strong` titles (`*-text` pushed 55% toward white in dark, toward `neutral-950` in light). All four are different colours; every text pair is ≥ 4.5:1 on both fills.
- **Background.** `background-subtle` is always slightly recessed, darker than `background-default`, in every palette and mode (generic dark: `neutral-950` mixed 35% toward black). The shell reads it only for light mode (`surfaceContainer` and `surfaceContainerHigh`).
- **Scrim.** Each palette's scrim is its own `neutral-950` at 0.72 (dark) or 0.48 (light); Wernix dark keeps `rgba(2,6,10,0.72)`.
- **Status.** `500` is for icons and borders only. Text uses `100` in dark and `900` in light. Never colour alone: add an icon and a word.
- **Focus** always uses `focus-ring`, even on danger buttons.
- **Disabled** (`disabled-*`) is exempt from WCAG contrast when genuinely inactive.
- **One primary action per view.**

## E. In Wernix Shell

The shell ships all seven palettes as native themes, listed first in `data/themes/index.json` (Wernix, then Verdigris, Multani, Foundry, Nightshade, Jamun, Graphite), each with a Dark and a Light variant and, behind the Easter egg, a Tinted dark variant. The community themes (Catppuccin, Gruvbox and so on) follow them and have no Tinted variant. Wernix keeps the folder id `wernixos`: it is the default theme and the base layer every other theme falls back to (see `services/Theme.qml`), so the id stays.

**Single source.** `docs/design/wernix-colors.css` is the master file. `data/themes/wernix_css.py` reads it the way a browser would (cascade, specificity, `var()`, `color-mix()`), and `python3 data/themes/build_native.py` writes from it:

- `data/themes/<id>/dark.json` (Deep), `dark-tinted.json` and `light.json` for every palette,
- `docs/design/wernix-tokens.json`, the resolved export (every token of every palette in `light`, `dark` and `dark-tinted`),
- the swatches and the `variants` flag of the native entries in `data/themes/index.json`.

`assets/wallpapers/generate.py` reads the same CSS through `wernix_css.py`. To change a colour, edit the CSS, run `python3 docs/design/test_colours.py`, then re-run `build_native.py` (and `generate.py` if the dark pictures should follow); never edit the theme JSON by hand.

**Which file the shell loads.** `Settings.theme.themeVariant` (`"deep"` by default, or `"tinted"`) picks `dark.json` or `dark-tinted.json` for a native theme in its dark flavour; light mode and every other theme ignore it (the choice is kept for the next time dark mode is on). The same switch picks the Wernix base layer. The "Apply to apps" targets (GTK, Qt, kitty and Ghostty, Hyprland borders) are written from the loaded theme, so they follow the variant.

**Role mapping.** The shell reads Material-style role names; the generator maps the colour-system tokens onto them like this.

| Shell role | Token (dark / light) |
|---|---|
| `background`, `surface`, `onBackground`, `onSurface` | `background-default`, `text-primary` |
| `onSurfaceVariant` | `text-secondary` |
| `surfaceContainerLowest` | dark: `surface-sunken`; light: `surface-default` |
| `surfaceContainerLow` | dark: `background-default`; light: `surface-default` |
| `surfaceContainer` | dark: `surface-default`; light: `background-subtle` |
| `surfaceContainerHigh`, `surfaceVariant` | dark: `surface-raised`; light: `background-subtle` |
| `surfaceContainerHighest`, `tertiaryContainer` | dark: `surface-overlay` (or `border-default` if it equals `surface-raised`); light: `border-default` |
| `surfaceBright` | dark: `surface-hover` (same fallback); light: `surface-default` |
| `surfaceHover` | `surface-hover` (new: dark `neutral-750`, Wernix `--night-hover`; light `neutral-200`) |
| `surfaceDim` | `surface-sunken` |
| `primary`, `surfaceTint` | `accent-default` (Wernix dark: `accent-300`) |
| `onPrimary` | `accent-foreground` (Wernix dark: the night background, i.e. dark text on silver buttons) |
| `primaryContainer`, `onPrimaryContainer` | `accent-subtle`, `accent-subtle-foreground` |
| `secondary` | `text-link` |
| `secondaryContainer`, `onSecondaryContainer` | `surface-selected`, `text-on-selected` (selected sidebar rows and badges) |
| `tertiary` | `text-tertiary` |
| `outline` | `border-control` (3:1 against surfaces) |
| `outlineVariant` | `border-default` (what the shell draws as its hairlines: `Theme.outline`) |
| `error`, `onError` | `error-solid`, `error-solid-foreground` |
| `errorHover` | `error-solid-hover` (new: `error-600`) |
| `errorContainer`, `onErrorContainer` | `error-bg`, `error-text` |
| `success`, `warning`, `info` | `success-icon`, `warning-icon`, `info-icon` (the 500 steps) |
| `successContainer`, `onSuccessContainer` | `success-bg`, `success-text` |
| `onSuccess` | `error-solid-foreground` |
| `inverseSurface`, `inverseOnSurface` | `text-primary`, `background-default` |
| `inversePrimary` | the other mode's `accent-default` |
| `primaryFixed*`, `secondaryFixed*`, `tertiaryFixed*` | fixed steps of the accent and neutral ramps as written (Deep), the same in every mode and variant |
| `scrim` | the RGB of the `scrim` token (the shell applies its own opacity) |
| `term0`..`term15` | accent, link, text and border tokens for the neutral slots; the four status 500s blended toward their 100 (dark) or 900 (light) anchor for the colour slots, brighter again for 9 to 14 |

Status 500 is for icons and fills, as the rules above say. The shell draws `success`, `warning` and `info` only as icons and tinted fills, so it uses the 500 steps directly. `surfaceHover` and `errorHover` are in every native theme file; community themes leave them out and get Wernix's from the base layer.

**Depth.** The shell does not draw the surface roles at the lightness the file gives them. `ladder` in `utils/Colours.js` (read by `services/Theme.qml`) sets one OKLab ladder for every theme, the Dynamic one included, and keeps each colour's hue: background < panel < tile (`surface`) < raised (`surfaceHigh`). Dark panels are at least L 0.215 with the background 0.045 below; tiles are +0.06 and raised +0.11 (a fifth less in already lifted themes), and `surfaceTop` (hover, tracks, off switches) +0.155. In light themes the panel is at most 0.92, the background 0.035 below, tiles +0.035, raised +0.065, and `surfaceTop` is 0.05 darker than the panel. Hairlines are pushed far enough from the tile to stay visible. A `CutShape` filled with `Theme.panel` gets a faint 1 px rim (`Theme.edge`). `node tests/depth.test.mjs` checks the order and the text contrast for every theme file. The bar, the exported app themes and boot/login still use the file's colours as written.

**Boot and login.** The SDDM theme, the Plymouth splash and the logo files default to Wernix Deep: background `#0a0f12`, logo strokes and text `#e6eaed` (`night-text`), core `#9eb9cb` (`accent-300`). `sync-sddm.sh` still replaces the SDDM colours with your shell theme.
