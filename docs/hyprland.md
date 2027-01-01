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
hl.bind("ALT + Tab",         hl.dsp.global("wernixshell:switcher"),     { repeating = true })   -- window switcher, see below
hl.bind("ALT + SHIFT + Tab", hl.dsp.global("wernixshell:switcherBack"), { repeating = true })   -- the other way round
hl.bind("ALT + code:64",     hl.dsp.global("wernixshell:switcherRelease"),                      -- letting go of Alt goes there
        { release = true, transparent = true, ignore_mods = true, non_consuming = true })
hl.bind("SUPER + Z",         hl.dsp.global("wernixshell:snap"))         -- snap layouts: a place for the active window, see below
hl.bind("SUPER + mouse:272", hl.dsp.global("wernixshell:snapDrag"),     { transparent = true, non_consuming = true })   -- snap by dragging
hl.bind("SUPER + Escape",    hl.dsp.global("wernixshell:session"))      -- power menu
hl.bind("SUPER + V",         hl.dsp.global("wernixshell:clipboard"))    -- clipboard history
hl.bind("SUPER + CTRL + S",  hl.dsp.global("wernixshell:capture"))      -- capture menu: screenshot, record, pick a colour, copy text
hl.bind("SUPER + CTRL + T",  hl.dsp.global("wernixshell:captureText"))  -- copy the text in an area of the screen
hl.bind("SUPER + F1",        hl.dsp.global("wernixshell:keybinds"))     -- shortcut cheat sheet
hl.bind("SUPER + L",         hl.dsp.global("wernixshell:lock"))         -- lock (switch it on in Settings > Power first)
hl.bind("SUPER + SHIFT + T", hl.dsp.global("wernixshell:settings"))     -- Settings window
```

Hyprland runs every bind on the same keys, so remove or change those you had on them. Its example config has two:
`SUPER + V` (floating on and off) would also float a window each time you open the clipboard history, and `ALT + Tab`.

### Tap Super for the launcher

The first bind above is a **release bind** on the Super key: Hyprland runs it when Super is let go, and only when no
other key was pressed while it was down. So a tap opens the launcher, while `Super + Q`, `Super + 1` and every other
combo behave exactly as before (Hyprland cancels the release bind as soon as another key joins in). Two things to know:
holding Super for a long time and letting go alone still counts as a tap, and the `{ release = true }` table is what
makes it a release bind: without it the launcher would open on every Super press. The shell accepts either: the launcher's
global shortcut handles both a press and a release.

### Alt+Tab, the window switcher

The three `ALT` binds above belong together. One quick Alt+Tab goes back to the previous window; hold Alt and press Tab
again (or Shift+Tab, the arrows, the wheel, the pointer) for the others. Letting go of Alt goes to the selected one, `Esc`
leaves things as they are, `Delete` or a middle click closes a window. Windows of every workspace are in it.

The third bind tells the shell that Alt went up. `code:64` is the left Alt key: with its name, `Alt_L`, Hyprland 0.57 skips
the bind when Alt comes up before Tab. If you have swapped Alt and Super, use `code:133`. Keep all four of its options:

- `release`: it runs when Alt is let go, not when it is pressed;
- `transparent`: without it Hyprland cancels it as soon as Tab joins in, as it does with the Super tap;
- `ignore_mods`: it also runs while Shift is still down;
- `non_consuming`: Alt keeps working in your programs, for menus and shortcuts.

Without that bind the switcher still sees Alt go up once it is on the screen, but a very quick tap can be over before
that, and it then stays open until you press a key or click. If you switch with the right Alt key, add the same line with
`ALT + code:108`. Remove or change any other bind you have on `ALT + Tab`.

### Snap layouts

`Super + Z` shows the layouts for the active window: halves, thirds, two thirds and one third, quarters, the whole screen and
centred (on a screen that is taller than wide, rows in place of columns). Click a zone, use the arrows and Enter, or press two
numbers: the layout, then the zone in it. The window then floats at exactly that place, with the same gaps and border as your
tiled ones. Then you can choose other windows of the workspace for the zones that are left; `Esc` skips that. To undo it,
choose the same zone again or the last picture, "Back to tiled" ("Back to its place" for a window that was floating before).

**By dragging**: hold a **floating** window at the left or right edge of the screen (half), in a corner (quarter) or at the top
(all of it). The place lights up, and the window goes there when you let go. This needs the second bind above, on the same keys
that move your windows (`hl.dsp.window.drag()`, usually `SUPER + mouse:272`), and it does not replace that one. Keep its options:

- `transparent`: starting a drag makes Hyprland skip every other bind on the same button, except transparent ones;
- `non_consuming`: the click still reaches whatever it would have reached.

Good to know:

- Dragging a tiled window stays Hyprland's own: it moves the tile. Programs that you drag by their own title bar do not snap
  either, because Hyprland tells nobody about such a drag.
- Between press and release of that bind the shell asks Hyprland about 25 times a second where the pointer is, and never
  otherwise. Switch it off in Settings > Wallpaper & style > Snap windows by dragging, or leave the bind out.
- Gaps and border are the general ones; those of a workspace rule or a window rule are not looked at. A program with a
  minimum size may stay larger than its zone, and a pseudotiled window is an ordinary tiled one when it goes back.

Quick has its own key, `Alt + Space`. See [quick.md](quick.md).

Everything is also reachable from a terminal, for scripts and keybinds:

```bash
qs -c wernixshell ipc show                      # every target and function
qs -c wernixshell ipc call settings toggle
qs -c wernixshell ipc call quick toggle         # also: quick open, quick close, quick query "some text"
qs -c wernixshell ipc call launcher toggle
qs -c wernixshell ipc call themes setMode dark
qs -c wernixshell ipc call wallpaper random           # also: next, previous, togglePicker (what the bar button opens), toggleFavourite
qs -c wernixshell ipc call wallpaper set ~/Pictures/sea.jpg
# with a wallpaper for each screen these act on the focused one; to name a screen ("DP-1", "main" or "all"):
qs -c wernixshell ipc call wallpaper setOn DP-1 ~/Pictures/sea.jpg             # also: randomOn, nextOn, previousOn
qs -c wernixshell ipc call wallpaper screens         # the screens, which one is the main one, and their wallpapers
# ~/.local/state/wernixshell/wallpaper/path.txt is always the main screen's: the one at the top left until you choose another
# in Settings > Wallpapers. While it is unplugged another screen stands in, and path.txt has that one's.
qs -c wernixshell ipc call lock lock
qs -c wernixshell ipc call nightlight toggle
qs -c wernixshell ipc call vpn toggle                 # the last used one; also: on, off (all of them), list
qs -c wernixshell ipc call vpn connect Work           # by name or UUID; also: disconnect
qs -c wernixshell ipc call capture toggle             # the menu
qs -c wernixshell ipc call capture screenshot area    # or: window, screen
qs -c wernixshell ipc call capture record screen      # or: area; end it with: capture stop
qs -c wernixshell ipc call capture pick               # a colour
qs -c wernixshell ipc call capture text               # the text in an area of the screen
qs -c wernixshell ipc call notifs togglePanel       # quick settings; notifs toggleList: the notifications
qs -c wernixshell ipc call overview toggle
qs -c wernixshell ipc call switcher next               # also: previous, accept, cancel
qs -c wernixshell ipc call snap toggle
qs -c wernixshell ipc call snap to left                # the zones: snap to list; again, or snap to tiled: back
qs -c wernixshell ipc call dashboard toggle           # also: open, close
qs -c wernixshell ipc call today open 1               # 0 the day, 1 your projects; also: toggle, close
qs -c wernixshell ipc call timers start "10m tea"     # also: timers focus (start or stop a focus session), timers clear
qs -c wernixshell ipc call planner add "Buy milk"     # also: planner toggle
qs -c wernixshell ipc call phone ring                 # also: phone clipboard, phone send /full/path/to/file
qs -c wernixshell ipc call backup save ""             # settings and own themes, in Documents; or give a new file or a folder
qs -c wernixshell ipc call backup restore ~/setup.json   # without asking; also: backup undo, backup state (how it ended)
```
