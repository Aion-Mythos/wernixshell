# How the theme files are built

A theme file in `data/themes/<theme>/<variant>.json` maps a palette onto the shell's colour roles. The shell reads
only these keys: `background`, `surfaceContainer`, `surfaceContainerHigh`, `onSurface`, `onSurfaceVariant`,
`primary`, `onPrimary`, `outlineVariant` and `error`. The other Material-style keys are filled in for consistency.
Anything a file leaves out comes from the Wernix colour system (`data/themes/wernixos`).

The seven native themes (Wernix, Verdigris, Multani, Foundry, Nightshade, Jamun, Graphite) are generated, not written by hand: see `docs/design/colour-system.md` and `data/themes/build_native.py`.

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

Theme Center > "Apply the theme to" has a switch each for terminals (kitty, Ghostty), GTK, Qt (qtengine) and
Hyprland borders. When a switch is on the shell rewrites these files on every theme change:

| Target | Files |
|---|---|
| kitty | `~/.config/kitty/wernixshell.conf` (included from `kitty.conf`) |
| Ghostty | `~/.config/ghostty/themes/wernixshell` (`theme = wernixshell` in `config.ghostty`) |
| GTK | `~/.config/gtk-{3,4}.0/colors.css` (imported by `gtk.css`; both libadwaita and Breeze colour names) and the colour-scheme setting |
| Qt | `~/.config/qtengine/wernixshell.colors` (set as `colorScheme` in `config.json`) |
| Hyprland | live `hyprctl eval` of `general.col.active_border` and `inactive_border` |

Before the first change to a file you wrote, the shell saves `<file>.wernixshell.bak`. "Restore original files" copies
those back, removes the generated files and reloads Hyprland.
