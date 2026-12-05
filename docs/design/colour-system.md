# Wernix OS — Colour System 6

Seven palettes built in OKLCH, each with a light and a dark mode. **Wernix** is the default and the face of Wernix OS: rime frost by day, steel polar night after dark, one silver accent in both.

## A. Identity

- **Neutral first.** Most of the screen is tinted near-black or frost white; colour appears only where it means something.
- **One accent per palette**, each from a real material, spread around the colour wheel so no two palettes look alike.
- **Dark surfaces are lifted and tinted**, in the same range as Catppuccin, Rosé Pine and Tokyo Night (OKLCH L ≈ 0.20–0.25), never pure black, so elevation stays visible.
- **Status colours** sit outside each palette's accent hue and shift inside a palette when they would clash.

## B. Palettes

| Palette | Inspired by | Accent, dark | Background, dark | Light mode |
|---|---|---|---|---|
| Wernix | Rime frost by day; steel polar night with the same silver after dark | `#9eb9cb` | `#161d21` | `#4f6f84` on `#ebf1f6` |
| Verdigris | Copper patina on aged copper and bronze | `#337774` | `#0a1d1d` | `#337774` on `#f2f0ec` |
| Multani | Multan blue pottery: wet cobalt glaze straight out of the kiln | `#2b5edb` | `#131a25` | `#2b5edb` on `#ecf1f9` |
| Foundry | Industrial control rooms: machine-green paint, concrete, hazard yellow | `#4f7647` | `#141c14` | `#4f7647` on `#eef0f3` |
| Nightshade | Belladonna berries: glossy purple-black fruit with violet sheen | `#8241c8` | `#140f1c` | `#8241c8` on `#f2eefc` |
| Jamun | Jamun (Java plum): purple-black skin, magenta juice stain | `#984c79` | `#22151c` | `#984c79` on `#f6edf3` |
| Graphite | Pencil lead on paper: pure grey, no hue | `#6a6a6a` | `#191919` | `#6a6a6a` on `#f0f0f0` |

**Wernix dark** has its own surfaces (`--night-*` in the CSS): steel blue-grey, stepping lighter as they rise. Its buttons use the same silver ramp as light mode, one step lighter (`accent-300`) with dark text.

## C. Tokens

Three layers. Build UI against layers 2 and 3 only; then every palette works unchanged.

1. **Primitives**: `accent-50…900`, `neutral-50…950`, `success|warning|error|info-100/500/900`.
2. **Semantic**: `background-*`, `surface-*`, `text-*`, `border-*`, `accent-*`, status roles.
3. **Component**: `button-*`, `input-*`, `control-*`, `nav-*`, `card-*`, `dropdown-*`, `link-*`.

## D. Rules

- **Borders.** `border-subtle` and `border-default` (≈1.5:1) are decorative. Anything that marks a control uses `border-control` (≥3:1).
- **Selected state.** `surface-selected` is deliberately faint (≈1.0–1.2:1); always pair it with `accent-indicator` or `text-on-selected`.
- **Status.** `500` is for icons and borders only. Text uses `100` in dark and `900` in light. Never colour alone: add an icon and a word.
- **Focus** always uses `focus-ring`, even on danger buttons.
- **Disabled** (`disabled-*`) is exempt from WCAG contrast when genuinely inactive.
- **One primary action per view.**

## E. In Wernix Shell

The shell ships all seven palettes as native themes, listed first in `data/themes/index.json` (Wernix, then Verdigris, Multani, Foundry, Nightshade, Jamun, Graphite), each with a Dark and a Light variant. The community themes (Catppuccin, Gruvbox and so on) follow them. Wernix keeps the folder id `wernixos`: it is the default theme and the base layer every other theme falls back to (see `services/Theme.qml`), so the id stays.

**Single source.** `docs/design/wernix-tokens.json` is the unmodified export from the colour system (`assets/Code/wernix-tokens.json`). `python3 data/themes/build_native.py` resolves it into `data/themes/<id>/{dark,light}.json`, and `assets/wallpapers/generate.py` reads the same file. To change a colour, replace the token file and re-run both scripts; never edit the theme JSON by hand.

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
| `errorContainer`, `onErrorContainer` | `error-bg`, `error-text` |
| `success`, `warning`, `info` | `success-icon`, `warning-icon`, `info-icon` (the 500 steps) |
| `successContainer`, `onSuccessContainer` | `success-bg`, `success-text` |
| `onSuccess` | `error-solid-foreground` |
| `inverseSurface`, `inverseOnSurface` | `text-primary`, `background-default` |
| `inversePrimary` | the other mode's `accent-default` |
| `primaryFixed*`, `secondaryFixed*`, `tertiaryFixed*` | fixed steps of the accent and neutral ramps (same in both modes) |
| `scrim` | the RGB of the `scrim` token (the shell applies its own opacity) |
| `term0`..`term15` | accent, link, text and border tokens for the neutral slots; the four status 500s blended toward their 100 (dark) or 900 (light) anchor for the colour slots, brighter again for 9 to 14 |

Status 500 is for icons and fills, as the rules above say. The shell draws `success`, `warning` and `info` only as icons and tinted fills, so it uses the 500 steps directly.

