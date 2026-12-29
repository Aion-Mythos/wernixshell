# Beginner Friendly Layout Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Add a Windows-like "Beginner Friendly" layout beside today's "Ricer's Dream", and ship everything in one package.

**Architecture:** `shell.layout` picks the layout. Pure decisions live in `utils/Layout.js` (tested with Node). New screens live in `modules/beginner/`, are loaded by URL through `LazyLoader`, and reuse the existing services.

**Tech Stack:** QML on Quickshell 0.3+, Hyprland 0.57+, Node 22 tests, Rust (`wrx`), Arch PKGBUILD.

**Spec:** `docs/superpowers/specs/2026-12-29-beginner-layout-design.md`

## Global Constraints

- `shell.layout` is `"ricer"` (default) or `"beginner"`; anything else means `"ricer"`.
- User-facing names: "Ricer's Dream" and "Beginner Friendly".
- Ricer's Dream looks and behaves as before. `bar.*` and `dock.*` keys are never written by Beginner code.
- No Windows artwork, icons, sounds or product names in the UI.
- QML hygiene: no hex colours, no inline `component`, no `console.log`/`TODO`, no properties named `on<Capital>`. One component per file.
- Text sizes come from the existing list (`tests/typography.test.mjs`); animations use `Theme.dur()`.
- Every task ends green: `node tests/utils.test.mjs && node tests/qml-hygiene.test.mjs && node tests/fonts.test.mjs && node tests/typography.test.mjs && node tests/layout.test.mjs && node tests/dock.test.mjs`, and `QMLLINT=pyside6-qmllint node tests/qmllint.mjs` (`pip install PySide6-Essentials==6.12.1`).
- Node tests do not run QML. Each UI task also has a check on a real Hyprland desktop; if none is available, report it as not done.

## Review Focus

1. Switching layout while Settings or a panel is open: Settings stays open, every other panel closes, nothing is left holding the keyboard.
2. A broken Beginner QML file: Ricer's Dream still starts, and the IPC command to switch back works.
3. Small or second screens (1280x720, hotplug, many open apps): the taskbar scrolls its apps and never covers the clock; flyouts stay on screen.
4. An existing install with `~/.config/wrx/items.json` naming the old `pbd` and `wrx` items: `wrx update` still works.
5. A machine running `power-profiles-daemon`, `tlp` or `auto-cpufreq`: the package asks before replacing them, and the battery popout works afterwards.

---

### Task 1: Layout setting and bottom geometry

**Files:**
- Create: `utils/Layout.js`, `tests/layout.test.mjs`
- Modify: `config/Settings.qml`, `services/Theme.qml:63,75-76`, `modules/settings/pages/WallpaperStyle.qml`, `.github/workflows/ci.yml`, `packaging/PKGBUILD` (`check()`)

**Interfaces — Produces:**
- `Layout.current(value) -> "ricer"|"beginner"`; `Layout.list` = `[{value,label,note}]`
- `Settings.shell.layout`; `Settings.beginner.{taskbarSize:int=48, centred:bool=true, pins:var=null}`
- `Theme.beginner: bool`

- [ ] **Step 1: Failing test** in `tests/layout.test.mjs` (use the `load` helper pattern of `tests/utils.test.mjs`):

```js
ok(L.current("beginner") === "beginner" && L.current("ricer") === "ricer", "both layouts");
ok([undefined, null, "", "Beginner", 3].every(v => L.current(v) === "ricer"), "anything else is ricer");
ok(L.list.map(x => x.label).join() === "Ricer's Dream,Beginner Friendly", "names");
```
- [ ] **Step 2:** `node tests/layout.test.mjs` fails (no `utils/Layout.js`).
- [ ] **Step 3:** Write `utils/Layout.js`. Add the `shell` and `beginner` defaults and accessors to `config/Settings.qml` (first check neither group name is taken).
- [ ] **Step 4:** In `Theme.qml`: `beginner: Settings.shell.layout === "beginner"`; `barPosition: beginner ? "bottom" : "left"`; `barHeight: beginner ? Settings.beginner.taskbarSize : Settings.bar.height`; `rail: !beginner && Settings.bar.style !== "slate"`.
- [ ] **Step 5:** Add a `SelectRow` "Layout" (`settingId: "shell.layout"`) at the top of `WallpaperStyle.qml` and its entry in `SettingsIndex.raw`.
- [ ] **Step 6:** Add `node tests/layout.test.mjs` to CI and `check()`. Run the test line. Commit `Layout setting and bottom geometry`.

### Task 2: Per-layout loading and the taskbar

**Files:**
- Create: `services/DockApps.qml`, `services/LauncherKeys.qml`, `modules/beginner/{Beginner,Taskbar,TaskbarApps,StatusButton,BeginnerState}.qml`
- Modify: `shell.qml`, `modules/dock/Dock.qml`, `modules/launcher/Launcher.qml`, `modules/bar/Clock.qml`, `utils/Dock.js` (only if needed), `tests/dock.test.mjs`

**Interfaces — Consumes:** Task 1. **Produces:**
- `DockApps.items(pins, showRunning) -> [{id,pinned,windows}]`, `DockApps.open(item)`, `DockApps.toggled(pins, id) -> pins`
- `BeginnerState.notificationsOpen: bool`, `BeginnerState.closeAll()`
- `Clock.action: var` (default `() => TodayState.toggle()`)

- [ ] **Step 1: Failing tests** in `tests/dock.test.mjs` for a new pure `Logic.shown(items, running, known)`:

```js
const it = [{id:"a",pinned:true,windows:[]},{id:"b",pinned:false,windows:["1"]},{id:"gone",pinned:true,windows:[]}];
ok(D.shown(it, true, id => id !== "gone").map(i => i.id).join() === "a,b", "uninstalled pins without a window are hidden");
ok(D.shown(it, false, () => true).map(i => i.id).join() === "a,gone", "running apps can be left out");
```
- [ ] **Step 2:** Run it; fails. Add `shown(items, running, known)` to `utils/Dock.js`; passes.
- [ ] **Step 3:** Move `open`/pin logic from `Dock.qml` into `DockApps.qml`; `Dock.qml` calls it, behaviour unchanged.
- [ ] **Step 4:** Move the `GlobalShortcut` and `IpcHandler` from `Launcher.qml` to `LauncherKeys.qml`, loaded in both layouts.
- [ ] **Step 5:** In `shell.qml`, wrap `Bar`, `Dock`, `Corners`, `CornerButton`, `TopButton`, `Launcher`, `Center`, `SettingsWindow` in loaders active when `!Theme.beginner`; add `LazyLoader { active: Theme.beginner; source: "modules/beginner/Beginner.qml" }`. On layout change close launcher, control panel, popouts and `BeginnerState`; leave `SettingsState.open` alone (guard it against the old window's `onVisibleChanged`).
- [ ] **Step 6:** `Taskbar.qml`: one bottom `PanelWindow` per screen, exclusive zone = `Theme.barHeight`, namespace `wernixshell-bar`, fill `Theme.panel`. Centre: Start, Search (`QuickState.toggle()`), `TaskbarApps` (horizontal `ListView` of `DockItem`, pins from `Settings.beginner.pins ?? Apps.dockPins`, right click writes `beginner.pins`). Right: `Tray`, `StatusButton` (network and volume icons, toggles `Notifs.panelOpen`), `BatteryIndicator`, `Clock` with `action` toggling `BeginnerState.notificationsOpen`. Left-aligned when `centred` is false.
- [ ] **Step 7:** Test line and qmllint. Desktop check: switch with `qs -c wernixshell ipc call settings set shell layout beginner` and back; popouts, OSD, toasts, Quick and drawers sit above the taskbar. Commit `Beginner taskbar`.

### Task 3: Start menu

**Files:**
- Create: `modules/beginner/{StartMenu,StartPinned,StartResults}.qml`
- Modify: `modules/beginner/Beginner.qml`, `utils/Layout.js`, `tests/layout.test.mjs`

**Interfaces — Consumes:** `LauncherState.open`, `LauncherSearch.{homeApps,allApps,search,activate}`, `AppTile`, `SearchField`, `TodayState.show(0)`, `DashboardState.open`, `SessionState.open`. **Produces:** `Layout.startResults(results) -> results` without `kind === "action"`.

- [ ] **Step 1: Failing test:** `ok(L.startResults([{kind:"app"},{kind:"action"},{kind:"window"}]).map(r=>r.kind).join() === "app,window", "power actions are not one click away");`
- [ ] **Step 2:** Run; fails. Implement; passes.
- [ ] **Step 3:** `StartMenu.qml`: overlay window on the focused monitor, above the taskbar centre, open when `LauncherState.open`; click outside or Escape closes; resets text on open. Views: pinned (`homeApps(12)`), "All apps" (`allApps("All")`), results. Enter opens the first result. Footer: avatar and user name, Today, Dashboard, power (`SessionState.open = true`). `SearchField` gets a `placeholder` property (default unchanged); here `"Search"`.
- [ ] **Step 4:** Test line, qmllint, desktop check (tap Super, type, Enter). Commit `Beginner Start menu`.

### Task 4: Quick settings and notifications flyouts

**Files:**
- Create: `modules/notifications/NotifList.qml`, `modules/beginner/{Flyout,QuickFlyout,NotificationsFlyout}.qml`
- Modify: `modules/notifications/ControlPanel.qml`, `modules/beginner/{Beginner,BeginnerState}.qml`

**Interfaces — Consumes:** `Notifs.panelOpen`, `BeginnerState.notificationsOpen`, `QuickSettings`. **Produces:** `NotifList { }` (list, empty state, its Return/Delete keys); `Flyout { open; signal closeRequested(); default content }`.

- [ ] **Step 1:** Move the `ListView` from `ControlPanel.qml` into `NotifList.qml`. Desktop check: the Ricer control panel behaves as before. Commit `Extract NotifList`.
- [ ] **Step 2:** `Flyout.qml`: bottom-right card on the focused monitor, max height = screen minus taskbar minus 16, width `min(420, screen - 16)`.
- [ ] **Step 3:** `QuickFlyout` shows `QuickSettings` (scrolling, `low` under 800 px); `NotificationsFlyout` shows `NotifList` and "Clear all". Opening one of Start, quick, notifications closes the other two.
- [ ] **Step 4:** Test line, qmllint, desktop check at 1280x720. Commit `Beginner flyouts`.

### Task 5: Settings home

**Files:**
- Create: `modules/beginner/{SettingsHome,CategoryTile,CategoryPages}.qml`
- Modify: `utils/Layout.js`, `tests/layout.test.mjs`, `services/{SettingsState,SettingsIndex,DashboardState,SystemStats,PopoutState,QuickSearch}.qml`, `modules/settings/pages/{WallpaperStyle,Power}.qml`, `modules/dashboard/UserBadge.qml`

**Interfaces — Produces:**
- `Layout.groups(pageFiles) -> [{name, icon, pages:[file]}]`
- `Layout.visible(entries, layout) -> entries`
- `SettingsState.atHome: bool`, `SettingsState.show(file)`

Groups, in order: Personalisation (WallpaperStyle, ThemeCenter, Fonts); Network and internet (Network); Bluetooth and devices (Bluetooth); Sound (Audio); Screen (Display); Power and battery (Power, PbdPage); Apps (LauncherPage, NotificationsPage); Time and language (Region); Privacy and lock (LockStudio); About (About); Advanced settings (every file not listed above).

- [ ] **Step 1: Failing tests:**

```js
const files = ["WallpaperStyle","ThemeCenter","Fonts","DashboardPage","LauncherPage","QuickPage","NotificationsPage","TimersPage","Network","Bluetooth","Audio","Display","Power","PbdPage","Region","LockStudio","About","BrandNew"];
const g = L.groups(files);
ok(g.flatMap(x => x.pages).sort().join() === [...files].sort().join(), "every page once, also a new one");
ok(g.at(-1).name === "Advanced settings" && g.at(-1).pages.join() === "DashboardPage,QuickPage,TimersPage,BrandNew", "the rest");
const e = [{id:"a",sub:"pages/BarPage.qml"},{id:"b",sub:"pages/DockPage.qml"},{id:"bar.topButton"},{id:"c"}];
ok(L.visible(e,"beginner").map(x=>x.id).join() === "c" && L.visible(e,"ricer").length === 4, "rail settings hidden");
```
- [ ] **Step 2:** Run; fails. Implement; passes.
- [ ] **Step 3:** `SettingsState`: `toggle()` opening sets `atHome = true`; `show(file)`, `openEntry` and IPC `openPage` set it false. Replace every direct `SettingsState.page = SettingsIndex.pageIndex(...)` with `show(...)` (`grep -rn "pageIndex(" services modules`). `SettingsIndex.search` filters through `Layout.visible`. Dashboard preview and About sampling also require `!atHome` in Beginner.
- [ ] **Step 4:** `SettingsHome.qml`: `FloatingWindow` "Wernix Settings" with search box, tile grid, `CategoryPages` (group's page names, `PageHost`, Back), `SearchResults`, `SettingsMenu`, `SettingsUndo`; Escape and Alt+Left go back one level. Hide Bar and Dock links, and the top button row, when `Theme.beginner`. Add "Taskbar size" (40/48/56) and "Centre taskbar icons" rows in `WallpaperStyle` for Beginner only.
- [ ] **Step 5:** Test line, qmllint, desktop check: every tile, search, the gear in the flyout, switching layout from inside Settings. Commit `Beginner settings home`.

### Task 6: Welcome tour and docs

**Files:**
- Create: `modules/onboarding/StepLayout.qml`
- Modify: `modules/onboarding/Onboarding.qml`, `utils/Layout.js`, `tests/layout.test.mjs`, `README.md`, `docs/hyprland.md`

**Interfaces — Produces:** `Layout.steps(all, layout) -> steps`

- [ ] **Step 1: Failing test:** with `all = ["StepWelcome","StepLayout","StepBar","StepDone"].map(file => ({file}))`, assert beginner gives `StepWelcome,StepLayout,StepDone` and ricer gives all four.
- [ ] **Step 2:** Run; fails. Implement; passes.
- [ ] **Step 3:** `StepLayout.qml`: `Segmented` over `Layout.list` plus its note; insert after Welcome; `Onboarding.steps` goes through `Layout.steps`.
- [ ] **Step 4:** Document both layouts in `README.md`, and in `docs/hyprland.md` the way back: `qs -c wernixshell ipc call settings set shell layout ricer`.
- [ ] **Step 5:** Desktop check: break `Taskbar.qml` on purpose, confirm the command restores Ricer's Dream, undo. Test line. Commit `Choose the layout in the welcome tour`.

### Task 7: Single package

**Files:**
- Modify: `packaging/PKGBUILD`, `packaging/build-package.sh`, `packaging/pbd.install` (rename `wernixshell.install`), `wrx/src/update.rs`, `docs/DEPENDENCIES.md`, `README.md`
- Delete: `wrx/packaging/PKGBUILD` (keep `wrxd.service`, `org.wrx.policy`)

**Interfaces — Produces:** one package `wernixshell` (pkgver unchanged, pkgrel+1); wrx default item `package`.

- [ ] **Step 1: Gate.** Confirm package names that provide Blood 0.0.26 and wgpu-native v29 (`pacman -Ss`, AUR). If either is missing, stop and ask the owner; do not ship without the monitor silently or download binaries in `build()`.
- [ ] **Step 2: Failing Rust test** in `update.rs`: an `items.json` holding the old `pbd` and `wrx` default commands loads as one `package` item, other items untouched; a user-edited command is kept.
- [ ] **Step 3:** `cargo test --locked --manifest-path wrx/Cargo.toml` fails.
- [ ] **Step 4:** In `update.rs`: replace the `pbd` and `wrx` defaults with `package` in `~/code/wernixshell`: `bash packaging/build-package.sh && sudo pacman -U $noconfirm "$(ls -t dist/wernixshell-*.pkg.tar.zst | head -1)"`; it runs last (where `wrx` did, with the daemon restart note). Drop the `wernixd`, `exts` and `monitor` defaults (the package installs them). Migrate only exact old default commands. Test passes.
- [ ] **Step 5:** PKGBUILD: single `pkgname=wernixshell`; add pbd's, wrx's and the monitor's files, units, depends (`yay pacman git polkit btrfs-progs util-linux dbus`) and `backup=(etc/pbd/pbd.toml)`; remove `power-profiles-daemon` from `depends`; `provides=(wernixd wrx pbd power-profiles-daemon)`; `replaces=(wernixd wrx pbd ortiplex)`; `conflicts=(wernixd wrx pbd ortiplex power-profiles-daemon tlp auto-cpufreq)`; `check()` also tests `wrx`. Monitor installs as `/usr/bin/wernix-monitor` with its unit.
- [ ] **Step 6:** `build-package.sh` builds and reports one package.
- [ ] **Step 7:** `bash packaging/build-package.sh` on Arch; `pacman -Qlp dist/wernixshell-*.pkg.tar.zst` lists `qs`, `exts`, `wernixd`, `wrx`, `pbd`, `wernix-monitor`. On a test machine with power-profiles-daemon: install, open the battery popout. Docs updated. Commit `One package for the whole of Wernix Shell`.
