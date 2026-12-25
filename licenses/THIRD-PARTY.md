# Third-party notices

Wernix Shell itself is GPL-3.0-only (see `../LICENSE`). The data and font files below come from other projects
under their own licences. All of these licences are compatible with distributing them inside a GPL-3.0 package.

## Colour palettes (data/themes/)

### A. Written for Wernix Shell from the official palette

Catppuccin, Gruvbox, Rosé Pine and One Dark were first checked as Caelestia-generated schemes that contain none of
the upstream's colours. They were replaced (2026-11-28) with files built by mapping each project's official palette
onto the shell's colour roles (the mapping is described in `docs/themes.md`). These files are our own work
containing the upstream colour values, so the upstream notice must stay with them.

| Theme (variants) | Upstream source of the colour values | Licence | Notice |
|---|---|---|---|
| Catppuccin (Mocha, Latte) | catppuccin/palette `palette.json` v1.8.0 | MIT | Copyright (c) 2021 Catppuccin |
| Rosé Pine (Main, Dawn) | rose-pine/palette `dist/css/rose-pine.css` | MIT | Copyright (c) mvllow |
| Gruvbox (Dark, Light, medium contrast) | morhetz/gruvbox `colors/gruvbox.vim` | MIT/X11, declared in the README (the repo has no LICENSE file) | Pavel Pertsev (morhetz) |
| One Dark (Dark) | joshdick/onedark.vim `autoload/onedark.vim` | MIT | Copyright (c) 2015 Joshua Dick |
| One Light (Light) | atom/atom `packages/one-light-syntax/styles/colors.less` (HSL values converted to hex) | MIT | Copyright (c) 2011-2022 GitHub Inc. |

The One Dark values were cross-checked against Atom's One Dark HSL values: all five hues match exactly.

### B. Caelestia scheme data that holds the upstream's official colours

How these were checked: the Caelestia scheme files were searched for the upstream project's official colour values
(2026-11-28). They were added together in caelestia-cli PR #80 (2026-02-14), except Oxocarbon, which comes from the
old fork's own seed files. The files are GPL-3.0 data from caelestia-cli (Oxocarbon: MIT) that contain these palettes.

| Theme | Upstream project | Licence | Notice |
|---|---|---|---|
| Everforest | sainnhe/everforest | MIT | Copyright (c) 2019 sainnhe |
| Nord | nordtheme/nord | MIT | Copyright (c) 2016-present Sven Greb |
| Dracula | dracula/dracula-theme | MIT | Copyright (c) 2023 Dracula Theme |
| Solarized | altercation/solarized | MIT | Copyright (c) 2011 Ethan Schoonover |
| Tokyo Night | folke/tokyonight.nvim | Apache-2.0 | full text in `Apache-2.0-tokyonight.txt`; upstream has no NOTICE file (checked); the original palette is enkia/tokyo-night-vscode-theme (MIT) |
| Oxocarbon | nyoom-engineering/oxocarbon | MIT | Copyright (c) 2025 Nyoom Engineering |

Not verified: which upstream repo the caelestia-cli author took each B palette from. The table names the well-known one.

The MIT licence text, which applies to every MIT row above with the notice shown:

> Permission is hereby granted, free of charge, to any person obtaining a copy of this software and associated
> documentation files (the "Software"), to deal in the Software without restriction, including without limitation
> the rights to use, copy, modify, merge, publish, distribute, sublicense, and/or sell copies of the Software, and
> to permit persons to whom the Software is furnished to do so, subject to the following conditions:
>
> The above copyright notice and this permission notice shall be included in all copies or substantial portions
> of the Software.
>
> THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR IMPLIED, INCLUDING BUT NOT LIMITED
> TO THE WARRANTIES OF MERCHANTABILITY, FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL
> THE AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER LIABILITY, WHETHER IN AN ACTION OF
> CONTRACT, TORT OR OTHERWISE, ARISING FROM, OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER
> DEALINGS IN THE SOFTWARE.

## Font (assets/fonts/)

IBM Plex Sans, Copyright (c) IBM Corp., SIL Open Font License 1.1. The full text is in `../assets/fonts/OFL.txt`.

Dashboard typefaces (Latin subsets, from the Fontsource packages), all SIL Open Font License 1.1. The licence text, with
each project's copyright line, is in `fonts/<name>-OFL.txt`: Space Grotesk, Instrument Serif, Bricolage Grotesque,
Fraunces, Space Mono, IBM Plex Mono, Unbounded, Syne, Outfit and DM Serif Display.
The desktop clock also uses Zen Dots, Michroma and Jura (SIL OFL 1.1) and Syncopate (Apache License 2.0, which is
compatible with GPL-3.0); their licence texts are in `fonts/` too.

The desktop clock font list also bundles Orbitron, Audiowide, Krona One, Oxanium, Exo 2, Rajdhani, Lexend Zetta,
Bruno Ace, Aldrich, Anta, Gruppo, Train One, DotGothic16, Dela Gothic One and Big Shoulders Display (all SIL OFL 1.1,
see `licenses/fonts/clock-fonts-NOTE.txt`).

The poster clock's date and time use Montserrat (SIL OFL 1.1, Latin subset via Fontsource).

### The shell's own default and menu fonts (subsets made with `assets/fonts/build-fonts.py`)

So the shell needs no font packages, these are bundled as small woff2 subsets (Latin, Greek, Cyrillic, punctuation,
arrows, maths and box drawing; Material Symbols keeps only the icons the shell uses). Subsetting only removes glyphs;
the designs and names are unchanged. Licence texts are in `fonts/`.

| Font | Licence | Text |
|---|---|---|
| Material Symbols (Outlined, Rounded, Sharp), Google | Apache-2.0 | `fonts/material-symbols-Apache-2.0.txt` |
| JetBrains Mono Nerd Font (JetBrains Mono, patched by Nerd Fonts) | SIL OFL 1.1 | `fonts/jetbrains-mono-nerd-OFL.txt` |
| CaskaydiaCove Nerd Font (Cascadia Code, Microsoft, patched by Nerd Fonts) | SIL OFL 1.1 | `fonts/caskaydia-cove-nerd-LICENSE.txt` |
| Rubik, Hubert & Fischer, Meir Sadan, Cyreal | SIL OFL 1.1 | `fonts/rubik-OFL.txt`, `fonts/rubik-AUTHORS.txt` |
| Hack, Source Foundry Authors (based on DejaVu / Bitstream Vera) | MIT | `fonts/hack-LICENSE.txt` |
| Noto Sans, Google | Apache-2.0 | `fonts/noto-sans-LICENSE.txt` |
| Adwaita Sans, GNOME (based on Inter) | SIL OFL 1.1 | `fonts/adwaita-fonts-LICENSE.txt` |

The poster clock can also use Anurati, which is **not** bundled: its free file is for personal use. The shell uses it
only if you install it yourself.


## Rust libraries (exts/)

`exts` is part of Wernix Shell. The built program contains the libraries listed in `exts/Cargo.lock`, among them
`material-colors` (MIT or Apache-2.0), which makes the Material You palettes. All of them can be used under MIT,
Apache-2.0, Zlib or Unicode-3.0 terms.

## Rust libraries (wernixd/)

`wernixd` is part of Wernix Shell and GPL-3.0-or-later. The built program contains the libraries listed in
`wernixd/Cargo.lock`, among them `nucleo-matcher` (MPL-2.0, source on crates.io), which does the fuzzy matching, and
`notify` (CC0-1.0). The others are under MIT, Apache-2.0, ISC, Zlib, Unlicense, BSL-1.0 or Unicode-3.0 terms.
