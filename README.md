# Wernix Shell

A desktop shell for Hyprland on Arch Linux, written in QML for [Quickshell](https://quickshell.org).

![Wernix Shell screenshot](docs/screenshot.png)

It has two layouts, picked in the welcome tour or in Settings > Wallpaper & style > Layout:

- **Ricer's Dream** (the default): the rail, the drawer and every option described below.
- **Beginner Friendly**: a taskbar at the bottom with a Start menu, pinned and running apps, quick settings and
  notifications beside the clock, and a settings window that starts from large category tiles.

The list below describes Ricer's Dream. The dashboard, Today, Quick, lock screen, wallpapers and the other tools work in both.

- **Rail and drawer**: the bar is a solid strip in your accent colour on the left edge, with the workspaces as hexagons and
  the time large in the middle. Every panel slides out of it as one full-height drawer. The rail also fits the right, top
  or bottom edge, and six other bar styles are in Settings. Optional extras: app icons on the workspaces, the song that is
  playing, processor and memory use, and the window title.
- **Workspace overview** (Super+Tab): every workspace with live previews of its windows. Click to go there, drag a window to
  another workspace, middle click to close it, or use the keyboard.
- **Window switcher** (Alt+Tab): a row of live previews of all windows, the last used first. One quick tap goes back to the
  previous window. It needs three binds, see [docs/hyprland.md](docs/hyprland.md).
- **Window previews**: point at an open app in the dock or on the taskbar to see its windows, go to one or close it.
- **Unread badges**: the number of unread notifications on an app's icon, in the dock, on the taskbar and in the launcher. Apps
  that report their own count (Telegram, for example) show that one.
- **Snap layouts** (Super+Z): put the active window in a half, a third, a quarter, the middle or all of the screen, then choose
  windows for the rest. Or drag a floating window to a screen edge. See [docs/hyprland.md](docs/hyprland.md).
- **Dashboard** (the button at the top middle of the screen): it comes down over the whole screen with only a few large
  things: the time (nine clocks to choose from), what is next today, the song with its lyrics or the week's weather, and how the computer is doing. Choose its look, its
  background and what stands beside the time (live graphs, the busiest programs, app time...) in Settings, with a live picture.
- **Today** (click the clock): your day from top to bottom (tasks, events, weather by the hour), a task list, the month,
  the week's weather, a focus timer and a note.
- **Tasks with a day and time**: type "call Ali tomorrow 5pm" or "rent 1 feb every month" and get a reminder then. Events
  from `.ics` files in `~/.config/wernixshell/calendars` show with your tasks.
- **Work** (beside Today): your git projects with what is left to commit or push (a click opens a terminal there) and the
  servers that run on this computer.
- **Timers and focus sessions**: a countdown in the bar, Do Not Disturb while you focus, then a break.
- **Launcher** (tap Super): your most-used apps and open windows at once; type for one ranked list that switches to a
  running app or opens it. All apps by letter or category, favourites, app actions, calculator, power actions.
- **Quick** (Alt+Space): a KRunner-style search that slides out of the rail and grows as you type. One ranked list of files and folders (from the [wernixd](wernixd/README.md) file index), settings, calculator and unit
  conversions (no prefix needed), clipboard history, open windows, timers and tasks, `>` commands, `?` web and `:` emoji, with action buttons
  on the selected row. No apps (that is the launcher). See [docs/quick.md](docs/quick.md).
- **Notifications and quick settings**: the bell in the bar opens your notifications by app. The right corners of the screen
  open quick settings: Wi-Fi, Bluetooth, switches and sliders. Reply to a message from
  its popup; Do Not Disturb keeps popups away.
- **VPN**: a switch in quick settings and a key in the bar while one is on, for the WireGuard and other VPN connections of
  NetworkManager. Settings > Network adds one from a `.conf` or `.ovpn` file, switches and removes them.
- **Clipboard history** with a large preview, **session menu**, **searchable shortcut sheet**, **volume/brightness OSD**.
- **Sounds**, every one calculated by the shell itself (no recordings): a drive or USB device going in or out, the charger,
  Bluetooth, windows, workspaces, panels, switches, screenshots, the lock screen, notifications and warnings. Loudness, a
  switch for each group and a button to hear each sound are in Settings > Audio > Sounds. Three sound themes:
  Soft, Glass and Retro.
- **USB drives**: a button in the bar while one is plugged in, with the space left, Open and Eject. `eject` in Quick works too.
- **Your phone**, through KDE Connect: a mark in the bar while it is in reach, with its battery and signal, and buttons to ring
  it, send files or the clipboard and browse its files. Pair it in Settings > Phone. KDE Connect is started only when a phone is
  paired or you open that page, and then runs until you log out.
- **Capture menu**: screenshots of an area, a window or the screen, screen recording with or without sound, a colour
  picker, and **Copy text**: choose an area and the text in it is in the clipboard, in over 100 languages (with tesseract).
- **Night light**: warmer colours by hand, between two hours or from sunset to sunrise.
- **Power saver**: in Saver on battery the screen dims, its refresh rate drops and the keyboard light goes off.
- **pbd**, the power daemon in [pbd/](pbd/README.md): it warns and suspends from how the battery really behaves,
  and has its own page in Settings. It takes the place of power-profiles-daemon.
- **Desktop**: wallpapers (images that change in
  hexagon tiles from a different corner each time, in a circle that grows from the pointer, through pixels, as ASCII art or
  with a fade, videos), a poster clock, a mini music player (both draggable), a
  music visualiser.
- **Lock Screen Studio**: a live-preview settings page with a clock gallery (digital, stacked, analog, word clock in
  English and Urdu, poster), animations, blurred or album-art backgrounds, widgets, password styles, presets, an
  optional fingerprint and screensaver. Matching **SDDM login screen** and **Plymouth boot splash**, with the Wernix mark.
- **Wallpapers**: your own pictures and videos from your wallpaper folder (none ship with the shell for now), plus a first-run welcome tour.
  The wallpaper button in the bar, and on the taskbar, opens a strip to choose from; scroll on it for the next one, right click for a random one.
  Type to search by file name, and star your favourites (Ctrl + F, or F on a picture in Settings); the timer and Random can stay with them.
  Settings > Wallpapers can keep one wallpaper for light mode and another for dark mode, and with several monitors a wallpaper for each screen.
- **Settings window** with a Theme Center (Wernix, Catppuccin, Gruvbox, Rosé Pine, Everforest, Tokyo Night, Nord,
  Dracula, One Dark, Solarized, Oxocarbon, and a Dynamic theme made from your wallpaper), bar and desktop styling,
  fonts, network, Bluetooth, sound, display, power and more.
- **Back up and restore** (Settings > About): your settings and own themes in one readable file, to keep or to share. Private
  things (your place, name, folders, commands) are left out, you see what a file holds before it is used, and a restore can be undone.

## Install

1. Install the dependencies. You need [yay](https://aur.archlinux.org/packages/yay) for the ones from the AUR and for `wrx`. The full list, with what each one is for, is in [docs/DEPENDENCIES.md](docs/DEPENDENCIES.md).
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

One package, `wernixshell`, holds everything: the shell as a system config (`qs -c wernixshell` works with no link), the
SDDM and Plymouth themes, `exts`, `wernixd`, `wrx`, `pbd` and the system monitor (`wernix-monitor`, x86_64 only).

```bash
yay -S --needed blood-lang wgpu-native     # from the AUR; they build the system monitor
bash packaging/build-package.sh
sudo pacman -U "$(ls -t dist/wernixshell-*.pkg.tar.zst | head -1)"
sudo systemctl stop power-profiles-daemon auto-cpufreq tlp 2>/dev/null   # pbd will not start beside them
sudo systemctl enable --now pbd wrxd
systemctl --user enable --now pbd-agent wernixd
```

It replaces the separate `wrx`, `pbd` and `wernixd` packages, and power-profiles-daemon, TLP and auto-cpufreq. Say yes
when pacman asks to remove them: with `--noconfirm` it refuses, so make that first switch without `wrx update -y`.
Coming from the separate packages:

- A changed `/etc/pbd/pbd.toml` may have been kept as `/etc/pbd/pbd.toml.pacsave`.
- Copies built into `~/.local` hide the packaged ones: `cargo uninstall --root ~/.local exts wernixd`.

## wrx

`wrx` is the shell's system manager, in [wrx/](wrx/): install and remove packages, btrfs snapshots, and updates.
It comes with the package above. If pacman fails on the repository packages, `wrx update` stops there; a failed AUR
package or project is reported and the rest still run.

```bash
sudo systemctl enable --now wrxd         # the root daemon
wrx update                               # repository packages, the AUR, your projects, then the package
wrx rollback                             # the shell as it was before the last update
```

`wrx update` reads the projects from `~/.config/wrx/items.json` (name, clone folder, install command), written on the
first run for the clones it finds. It only fast-forwards, and skips a clone that has diverged or whose uncommitted changes are in the way.
`wrx cheat` lists every command.

## Licence

GPL-3.0-only. Fonts, theme data and brand assets keep their own licences: see [CREDITS.md](CREDITS.md) and
[licenses/THIRD-PARTY.md](licenses/THIRD-PARTY.md).
