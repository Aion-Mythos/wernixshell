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

## Keybinds

The shell offers these global shortcuts. Bind them wherever you like:

```lua
hl.bind("SUPER + Space",     hl.dsp.global("wernixshell:launcher"))     -- app launcher
hl.bind("SUPER + D",         hl.dsp.global("wernixshell:dashboard"))    -- dashboard
hl.bind("SUPER + Escape",    hl.dsp.global("wernixshell:session"))      -- power menu
hl.bind("SUPER + V",         hl.dsp.global("wernixshell:clipboard"))    -- clipboard history
hl.bind("SUPER + F1",        hl.dsp.global("wernixshell:keybinds"))     -- shortcut cheat sheet
hl.bind("SUPER + L",         hl.dsp.global("wernixshell:lock"))         -- lock (switch it on in Settings > Power first)
hl.bind("SUPER + SHIFT + T", hl.dsp.global("wernixshell:settings"))     -- Settings window
```

Everything is also reachable from a terminal, for scripts and keybinds:

```bash
qs -c wernixshell ipc show                      # every target and function
qs -c wernixshell ipc call settings toggle
qs -c wernixshell ipc call themes setMode dark
qs -c wernixshell ipc call wallpaper random
qs -c wernixshell ipc call lock lock
```
