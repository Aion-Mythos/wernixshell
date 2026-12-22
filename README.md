# Wernix Shell

The desktop shell of Wernix OS, written in QML for [Quickshell](https://quickshell.org) and running on Hyprland.

![Wernix Shell screenshot](docs/screenshot.png)
<!-- Screenshot placeholder: save a screenshot as docs/screenshot.png -->

- **Bar**: top, bottom, left or right, in a dozen styles (islands, pill, glass, floating, outline, neon, tabs, notch,
  dock...), with workspaces, clock, tray, volume, network, battery and notifications.
- **Dashboard**: grows out of the bar clock; weather, profile, calendar, system use, a media player, performance and weather tabs.
- **Launcher** (tap Super): a clean grid or list of apps with categories, favourites, fuzzy search, calculator, power
  actions, most-used apps first.
- **Quick** (Alt+Space): a KRunner-style search that starts as a dynamic-island pill on the top edge and morphs into a slim
  bar as you type. One ranked list of files and folders (from the `wernixd` file index), settings, calculator and unit
  conversions (no prefix needed), clipboard history, open windows, `>` commands, `?` web and `:` emoji, with action buttons
  on the selected row. No apps (that is the launcher). See [docs/quick.md](docs/quick.md).
- **Clipboard history**, **session menu**, **shortcut cheat sheet**, **volume/brightness OSD**, **notifications** with a
  history panel and Do Not Disturb.
- **Desktop**: wallpapers (images with crossfade, videos), a poster clock, a mini music player (both draggable), a
  music visualiser.
- **Lock Screen Studio**: a live-preview settings page with a clock gallery (digital, stacked, analog, word clock in
  English and Urdu, poster), animations, blurred or album-art backgrounds, widgets, password styles, presets, an
  optional fingerprint and screensaver. Matching **SDDM login screen** and **Plymouth boot splash**, with the Wernix mark.
- **Wallpapers**: 63 bundled, generated pictures (aurora, the Wernix hexagon logo, waves, shapes, glass; dark and light) in seven theme palettes, plus a first-run welcome tour.
- **Settings window** with a Theme Center (Wernix, Catppuccin, Gruvbox, Rosé Pine, Everforest, Tokyo Night, Nord,
  Dracula, One Dark, Solarized, Oxocarbon, and a Dynamic theme made from your wallpaper), bar and desktop styling,
  fonts, network, Bluetooth, sound, display, power and more.

## Install

1. Install the dependencies. The full list, with what each one is for, is in [docs/DEPENDENCIES.md](docs/DEPENDENCIES.md).
   Check your machine and get the exact install command with:

   ```bash
   git clone https://github.com/Aion-Mythos/wernixshell ~/.config/quickshell/wernixshell
   bash ~/.config/quickshell/wernixshell/packaging/wernix-doctor
   ```

2. Start it (`-d` runs it in the background; run only one shell at a time, two fight over the notification service):

   ```bash
   qs -c wernixshell -d
   ```

3. Start it with Hyprland and add the keybinds: see [docs/hyprland.md](docs/hyprland.md).

Try it without installing: `qs -p /path/to/wernixshell`.

Settings live in `~/.config/wernixshell/shell.json`; the Settings window edits it. Nothing in the shell depends on
where it is installed or on a particular user name.

## Login screen and boot splash

```bash
bash packaging/install-boot-themes.sh all        # SDDM login screen + Plymouth splash (asks for sudo)
bash packaging/install-boot-themes.sh autosync   # keep the login screen's colours, wallpaper and face in step with the shell
```

See [docs/lock-screen.md](docs/lock-screen.md) for the lock screen (off until you switch it on in Settings > Power).

## Arch package

`packaging/PKGBUILD` installs the shell as a system config (`qs -c wernixshell` works with no link), plus the SDDM and
Plymouth themes.

## Licence

GPL-3.0-only. Fonts, theme data and brand assets keep their own licences: see [CREDITS.md](CREDITS.md) and
[licenses/THIRD-PARTY.md](licenses/THIRD-PARTY.md).
