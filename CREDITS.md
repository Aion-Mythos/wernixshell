# Credits

Wernix Shell is licensed **GPL-3.0-only** (see `LICENSE`).

Reference projects, both checked on 2026-11-28 (the licence text is the plain GNU GPL version 3 in both, with no
"or later" grant in any file, so "only" is used):

| Project | Licence | Commit read |
|---|---|---|
| [caelestia-dots/shell](https://github.com/caelestia-dots/shell) | GPL-3.0-only (its `nix/default.nix` declares `gpl3Only`) | 77a7e1e |
| [end-4/dots-hyprland](https://github.com/end-4/dots-hyprland) | GPL-3.0 (no "or later"; treated as only) | 21733c3 |

## Adapted code

None. Every `.qml`, `.js` and `.mjs` file in this repository was written for Wernix Shell. They were compared
line by line against both reference repositories (2026-11-28). The only matches are single-line Quickshell API
idioms such as `WlrLayershell.layer: WlrLayer.Overlay` and `anchors.verticalCenter: parent.verticalCenter`,
which are not adapted code. If code is ever adapted, its file must start with:

    // SPDX-License-Identifier: <exact licence of the source repo>
    // Adapted from <repo> (<original file path>)

and be listed here.

## Adapted data

| Files | Source | Licence |
|---|---|---|
| `data/themes/{everforest,tokyonight,nord,dracula,solarized}/*.json` | scheme data of [caelestia-dots/cli](https://github.com/caelestia-dots/cli), copied through the old Wernix fork (`~/code/vaxison`, `data/schemes`); they contain the upstream palettes | GPL-3.0 |
| `data/themes/{catppuccin,gruvbox,rosepine,onedark}/*.json` | written for Wernix Shell from the official palettes (see `docs/themes.md`); Caelestia's generated versions were removed | own, with MIT colour values from upstream |
| `data/themes/oxocarbon/{dark,light}.json` | palette of nyoom-engineering/oxocarbon, generated for the old fork | MIT |

Upstream notices for every palette are in `licenses/THIRD-PARTY.md` (Tokyo Night's Apache-2.0 text is in
`licenses/Apache-2.0-tokyonight.txt`). The token key names (`primary`, `surfaceContainerHigh`, and so on) follow
the Material 3 naming used by Caelestia's scheme files.

## Design system and font

| Path | Source |
|---|---|
| `docs/design/*` | "Wernix OS Colour System" (own design package): tokens, accessibility report, README |
| `assets/fonts/{space-grotesk,instrument-serif,bricolage-grotesque,fraunces,space-mono,ibm-plex-mono,unbounded,syne,outfit,dm-serif-display,montserrat,syncopate,zen-dots,michroma,jura,orbitron,audiowide,krona-one,oxanium,exo-2,rajdhani,lexend-zetta,bruno-ace,aldrich,anta,gruppo,train-one,dotgothic16,dela-gothic-one,big-shoulders-display}-*.woff2` | Dashboard typefaces (Latin subsets via Fontsource), SIL Open Font License 1.1, licence texts in `licenses/fonts/`. Not GPL, only bundled |
| `assets/fonts/ibm-plex-sans-*.woff2`, `OFL.txt` | IBM Plex Sans (Latin subset via Fontsource), SIL Open Font License 1.1. This is not GPL and is only bundled |

## Ideas

Nothing was copied, but these projects shaped the structure: Caelestia Shell and end-4's dots-hyprland showed
what a Quickshell desktop shell can be.

## Brand assets

`assets/logo/` holds the Wernix OS logo files (`wernix-logo.svg`, `-light`, `-mono`, `wernix-icon.svg`). They are the
Wernix OS project's own artwork, supplied by its author, and are used here as the shell's identity. `components/WernixMark.qml`
redraws the same geometry as a theme-aware shape.
