# Hyprland setup

Wernix Shell runs on Hyprland 0.57 or newer with a **Lua** config (`~/.config/hypr/hyprland.lua`).

## Start it with Hyprland

```lua
hl.on("hyprland.start", function()
    hl.exec_cmd("qs -c wernixshell -d")                -- the shell (run only one shell at a time)
    hl.exec_cmd("wl-paste --watch cliphist store")     -- feeds the clipboard history (Super+V)
end)
```

The shell must be reachable by name: clone it to `~/.config/quickshell/wernixshell` (or link it there). The Arch package
(`packaging/PKGBUILD`) installs it as a system config, so `qs -c wernixshell` works without a link.

## Layouts

The shell has two: Ricer's Dream (the rail) and Beginner Friendly (a taskbar and Start menu). Switch in Settings >
Wallpaper & style > Layout. If the taskbar ever fails to show, this puts the rail back:

```bash
qs -c wernixshell ipc call settings set shell layout ricer
```

## Keybinds

The shell offers these global shortcuts. Bind them wherever you like:

```lua
hl.bind("SUPER + Super_L",   hl.dsp.global("wernixshell:launcher"), { release = true })   -- tap Super on its own: app launcher
hl.bind("ALT + Space",       hl.dsp.global("wernixshell:quick"))        -- Quick: search files, settings, windows, clipboard, calculator and more
hl.bind("SUPER + D",         hl.dsp.global("wernixshell:dashboard"))    -- the dashboard (also: the button at the top middle)
hl.bind("SUPER + T",         hl.dsp.global("wernixshell:today"))        -- your day, tasks and projects (also: click the clock)
hl.bind("SUPER + Tab",       hl.dsp.global("wernixshell:overview"))     -- workspace overview: see, move and close windows
hl.bind("SUPER + Escape",    hl.dsp.global("wernixshell:session"))      -- power menu
hl.bind("SUPER + V",         hl.dsp.global("wernixshell:clipboard"))    -- clipboard history
hl.bind("SUPER + CTRL + S",  hl.dsp.global("wernixshell:capture"))      -- capture menu: screenshot, record, pick a colour
hl.bind("SUPER + F1",        hl.dsp.global("wernixshell:keybinds"))     -- shortcut cheat sheet
hl.bind("SUPER + L",         hl.dsp.global("wernixshell:lock"))         -- lock (switch it on in Settings > Power first)
hl.bind("SUPER + SHIFT + T", hl.dsp.global("wernixshell:settings"))     -- Settings window
```

### Tap Super for the launcher

The first bind above is a **release bind** on the Super key: Hyprland runs it when Super is let go, and only when no
other key was pressed while it was down. So a tap opens the launcher, while `Super + Q`, `Super + 1` and every other
combo behave exactly as before (Hyprland cancels the release bind as soon as another key joins in). Two things to know:
holding Super for a long time and letting go alone still counts as a tap, and the `{ release = true }` table is what
makes it a release bind: without it the launcher would open on every Super press. The shell accepts either: the launcher's
global shortcut handles both a press and a release.

Quick has its own key, `Alt + Space`. See [quick.md](quick.md).

Everything is also reachable from a terminal, for scripts and keybinds:

```bash
qs -c wernixshell ipc show                      # every target and function
qs -c wernixshell ipc call settings toggle
qs -c wernixshell ipc call quick toggle         # also: quick open, quick close, quick query "some text"
qs -c wernixshell ipc call launcher toggle
qs -c wernixshell ipc call themes setMode dark
qs -c wernixshell ipc call wallpaper random           # also: next, previous, togglePicker (what the bar button opens)
qs -c wernixshell ipc call lock lock
qs -c wernixshell ipc call nightlight toggle
qs -c wernixshell ipc call capture toggle             # the menu
qs -c wernixshell ipc call capture screenshot area    # or: window, screen
qs -c wernixshell ipc call capture record screen      # or: area; end it with: capture stop
qs -c wernixshell ipc call capture pick               # a colour
qs -c wernixshell ipc call overview toggle
qs -c wernixshell ipc call dashboard toggle           # also: open, close
qs -c wernixshell ipc call today open 1               # 0 the day, 1 your projects; also: toggle, close
qs -c wernixshell ipc call timers start "10m tea"     # also: timers focus (start or stop a focus session), timers clear
qs -c wernixshell ipc call planner add "Buy milk"     # also: planner toggle
qs -c wernixshell ipc call backup save ""             # settings and own themes, in Documents; or give a new file or a folder
qs -c wernixshell ipc call backup restore ~/setup.json   # without asking; also: backup undo, backup state (how it ended)
```
