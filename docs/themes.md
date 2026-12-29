# How the theme files are built

A theme file in `data/themes/<theme>/<variant>.json` maps a palette onto the shell's colour roles. The shell reads
only these keys: `background`, `surfaceContainer`, `surfaceContainerHigh`, `onSurface`, `onSurfaceVariant`,
`primary`, `onPrimary`, `outlineVariant` and `error`. The lightness of the surfaces and hairlines is adjusted when drawn, so panels, tiles and raised parts always stand apart (see *Depth* in `docs/design/colour-system.md`). The other Material-style keys are filled in for consistency.
Anything a file leaves out comes from the Wernix colour system (`data/themes/wernixos`).

The seven native themes (Wernix, Verdigris, Multani, Foundry, Nightshade, Jamun, Graphite) are generated, not written by hand, from `docs/design/wernix-colors.css`: see `docs/design/colour-system.md` and `data/themes/build_native.py`. Each has three files: `dark.json` (Wernix Deep, the default dark look), `light.json` and `dark-tinted.json` (the Tinted dark variant, see Easter eggs below). Community themes have only their own files.

Mapping used for Catppuccin, Rosé Pine, Gruvbox, One Dark and One Light:

| Role | Taken from |
|---|---|
| `background` | the palette's base background |
| `surfaceContainerLowest` | the palette's darkest (dark themes) or lightest (light themes) neutral |
| `surfaceContainerLow`, `surfaceContainer`, `surfaceContainerHigh`, `surfaceContainerHighest` | the next four neutral steps, moving away from the background |
| `onSurface`, `onSurfaceVariant` | the main text colour and the dimmer text colour |
| `outline`, `outlineVariant` | the "muted/comment" grey and a neutral step |
| `primary`, `secondary`, `tertiary` | the palette's accent colours (for example Catppuccin mauve, blue, pink) |
| `error`, `success`, `warning`, `info` | the palette's red, green, yellow/orange and blue/cyan |
| `onPrimary` (and the other `on*`) | the background colour, for text on an accent |
| `*Container` | the `surfaceContainerHigh` neutral; `errorContainer` and `successContainer` are 20% of the accent mixed into the background |

Colours that the upstream palette does not have are blended from palette colours: Rosé Pine dark's darkest and
second-darkest surface, One Dark's darkest surface, One Light's surface steps, and the `*Container` mixes above.

## Applying the theme to other programs

Theme Center > "Apply to apps" has a switch each for terminals (kitty, Ghostty), GTK, Qt (qtengine) and
Hyprland borders. When a switch is on the shell rewrites these files on every theme change:

| Target | Files |
|---|---|
| kitty | `~/.config/kitty/wernixshell.conf` (included from `kitty.conf`) |
| Ghostty | `~/.config/ghostty/themes/wernixshell` (`theme = wernixshell` in `config.ghostty`) |
| GTK | `~/.config/gtk-4.0/colors.css` and `~/.config/gtk-3.0/wernixshell.css` (imported by `gtk.css` through `colors.css`; both libadwaita and Breeze colour names) and the colour-scheme setting. Open GTK 3 apps show new colours after you reopen them. KDE's own GTK sync is switched off (`gtkconfig` in `~/.config/kded5rc`), because it overwrites these files and that crashes Spotify; so GTK settings changed in KDE's System Settings no longer reach GTK apps |
| Qt | `~/.config/qtengine/wernixshell.colors` (set as `colorScheme` in `config.json`) |
| Hyprland | live `hyprctl eval` of `general.col.active_border` and `inactive_border` |

Before the first change to a file you wrote, the shell saves `<file>.wernixshell.bak`. "Restore original files" copies
those back, removes the generated files and reloads Hyprland.

The files are written from the theme that is loaded, so they follow light or dark mode and the Deep or Tinted variant at once.

## Easter eggs

**The warm sun (Tinted dark).** Every Wernix palette has a second dark look: *Tinted*, with lifted, clearly coloured surfaces in the manner of Catppuccin, next to the default near-black *Deep*. It has no menu entry and is not in the Settings search. In the header of Theme Center, at the right end of the title, sits a tiny sun that is faint on purpose: it warms up when the pointer is over it, shows a pointer cursor, and after the pointer has rested on it for 1.5 seconds a tooltip says "Something warmer…".

- Clicking it switches the dark look of the current palette between Deep and Tinted. The sun spins once and a quiet toast says "Tinted mode unlocked" or "Back to deep". The spin is skipped when animations are off (Settings > Animations, reduced motion).
- The choice is saved as `theme.themeVariant` (`"deep"` by default, or `"tinted"`) in `shell.json`, and the sun glows a little warmer while Tinted is on.
- In light mode the variant has no visible effect. The sun still toggles and remembers the choice for the next time dark mode is on (the toast then adds "You will see it in dark mode.").
- Community, custom and Dynamic themes have no variants: the sun spins and a toast says "This theme has no tint". Nothing is saved.
- Tinted uses the same wallpapers as Deep (there are no `-tinted` pictures; see `assets/wallpapers/README.md`).
- Setting the value by hand works too: `"theme": { "themeVariant": "tinted" }`. Reset by deleting the key.
