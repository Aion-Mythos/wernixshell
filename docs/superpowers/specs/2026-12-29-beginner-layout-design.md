# Beginner Friendly layout: design

Date: 2026-12-29. Status: waiting for approval.

## Intent

wernixshell gets two layouts in one shell and one package:

- **Ricer's Dream**: today's wernixshell, unchanged. The default.
- **Beginner Friendly**: a Windows-like desktop with its own taskbar, Start menu, quick settings and settings home.

Switching layouts changes how the desktop is built, not only its colours. The likely reason (our reading): people
new to Wernix OS should feel at home, while current users lose nothing.

## Goals

- Pick a layout in the welcome tour and in Settings; it applies at once, with no restart.
- Ricer's Dream looks and behaves exactly as before.
- Beginner Friendly reuses the existing components and services.
- One package installs everything.

## Not goals

- A second shell, a fork, or copies of services.
- Copying Windows artwork, icons, sounds or names. Only the familiar arrangement.
- Rewriting the existing settings pages.

## Approaches considered

1. **Layout switch with its own screens (chosen).** New screens on shared services. Cost: a second set of screens.
2. **Another bar style.** Quickest, but the drawer and Settings would stay as they are.
3. **A second shell.** Full isolation, but every fix made twice and a restart to switch.

## What the user sees

    +------------------------------------------------------------------+
    |        [Start] [Search] [pinned and open apps]  ^ net vol  14:30 |
    +------------------------------------------------------------------+

**Taskbar** (bottom, every monitor, always visible, reserves its space)
- Centre: Start, Search, apps. Click opens, focuses or cycles; right click pins or unpins (as the dock does now).
- Right: tray, a network/volume/battery button, clock with date.

**Start menu** (above the middle of the taskbar; tap Super or click Start)
- Search box, pinned apps, "All apps", links to Today and the Dashboard, your picture and name, power button.
- The taskbar Search button opens Quick. Today and the Dashboard also keep their keybinds.

**Quick settings** (above the status button): the current switches and sliders.

**Notifications** (above the clock): the current notification list.

**Settings**: a home screen with a search box and large tiles:
Personalisation, Network and internet, Bluetooth and devices, Sound, Screen, Power and battery, Apps,
Time and language, Privacy and lock, About. A tile opens the existing pages of that group, with a Back button.
The layout choice is in Personalisation. "Advanced settings" lists every remaining page.
Pages that only make sense for the rail (Bar, Dock) are hidden, in the pages and in search.

## How it is built

**The choice.** `shell.layout` in `shell.json`: `"ricer"` (default) or `"beginner"`. Anything else means `"ricer"`.

**Geometry.** `Theme.barPosition` is fixed to `"left"` today. It becomes `"bottom"` in Beginner Friendly, and the
taskbar uses panel colours, not the accent rail. Popouts, drawers, notifications and the OSD already read the
`barTop/Bottom/Left/Right` values; each one needs checking at the bottom.

**Loading.** `shell.qml` loads per layout:

| Ricer's Dream only | Beginner Friendly only | Both |
|---|---|---|
| Bar, Dock, Corners, CornerButton, TopButton, drawer launcher, drawer control panel, Settings window | Taskbar, Start menu, two flyouts, Settings home | wallpaper, lock, popups, toasts, OSD, sounds, session, clipboard, capture, overview, Quick, dashboard, Today, popouts, keybind sheet, welcome tour |

The launcher's global shortcut and IPC target move out of `Launcher.qml` to a shared place, so tap Super opens the
launcher or the Start menu. Existing keybinds keep working. Switching closes any open panel.

**Reuse.**

| New piece | Built from |
|---|---|
| Taskbar apps | `utils/Dock.js`, `DockItem`; pin/open logic moved out of `Dock.qml` so both use it |
| Taskbar status | `Tray`, `BatteryIndicator`, `Clock` |
| Start menu | `LauncherSearch`, `Apps`, `AppTile`, `SearchField` |
| Quick settings | `QuickSettings.qml` |
| Notifications | the list inside `ControlPanel.qml`, moved to `NotifList.qml` so both use it |
| Settings home | `PageHost`, the existing pages, `SettingsIndex` search |

New screens live in `modules/beginner/`.

**What each layout remembers.** Ricer keys (`bar.*`, `dock.*`) are not touched. Beginner-only choices go in a new
`beginner` group (taskbar size, centred or left icons, pinned apps). Theme, wallpaper, sound, network and other
system settings are shared.

**Welcome tour.** A new "Layout" step after Welcome. The "Bar" step is skipped for Beginner Friendly.

## Single package

The `wernixshell` package holds both layouts, `exts`, `wernixd`, `wrx`, `pbd` and the system monitor.
`wrx/packaging/PKGBUILD` and the separate `pbd` package are folded in.

- `pbd` replaces `power-profiles-daemon` and conflicts with `tlp` and `auto-cpufreq`, so the one package does too.
- The monitor needs Blood 0.0.26 and wgpu-native to build. If they cannot be declared as build dependencies,
  the package cannot include the monitor until that is solved.
- Installing enables no service that is not enabled today.

## Errors

A Beginner screen that fails to load must not leave a blank desktop with no way back:
`qs -c wernixshell ipc call settings set shell layout ricer` always works, and is documented.

## Testing

- Node tests for the layout choice, the page groups (every page reachable) and the moved dock logic.
- The existing tests, QML hygiene check and qmllint stay green.
- On a real Hyprland desktop: both layouts, live switching both ways, two monitors, a small screen.

## Order of work

1. Layout setting, per-layout loading, taskbar.
2. Start menu.
3. Flyouts.
4. Settings home.
5. Welcome tour and docs.
6. Single package.

## Left to the builder

Sizes, spacing and animations, following the existing theme and `CutShape` style.
