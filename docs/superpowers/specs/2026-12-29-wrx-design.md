# wrx: the Wernix OS manager inside wernixshell

Approved 2026-12-29.

## Why

Ortiplex is being retired. Its job moves into wernixshell under the name `wrx`, so one repo holds the shell and the
tool that manages and updates it.

## Goals

- `wrx` has Ortiplex's system commands only: install, remove, search, get, cheat, snap, snaps, fallback,
  letmeripp, and the root daemon behind them. Changed 2026-12-29: take only part of Ortiplex.
- The desktop commands (screenshot, record, clipboard, emoji, wallpaper, toggle, resizer, shell) are not ported.
  The keybinds that used them move to the shell's own tools.
- `wrx update` updates everything: pacman and AUR packages, Wernix Shell, its helpers (wernixd, pbd, monitor), the
  other projects Aion builds (the kernel, oyster, extilon, ...), and wrx itself.
- `wrx rollback` returns the shell to the commit it was on before the last update.
- Terminal only.

Not goals: a shell settings page, Quick actions, new commands beyond the above.

## Approaches

1. **Move Ortiplex's Rust into `wrx/` (chosen).** Keeps snapshot and install code already in daily use. Only the
   system parts are moved, not the desktop commands.
2. Fresh small rewrite, desktop actions handed to the shell. Less code, but rewrites snapshots and passwordless
   installs, where mistakes are costly.
3. Write it in Blood. Everything new, the most work.

## Design

**Move.** Ortiplex's system code, its tests and packaging go to `wrx/`. Names change: `wrx`, `wrxd` (root daemon),
`wrx-root` (yay's sudo), `/run/wrx.sock`, `~/.config/wrx/`, `~/.local/state/wrx/`, `~/.cache/wrx/`, `WRX_*`
variables, polkit actions `org.wrx.*`. MIT notice stays with the code.

**Install.** A package in `wrx/packaging` puts `wrx` in `/usr/bin`. The root daemon never runs from a file the user
can write. The package replaces `ortiplex`.

**What gets updated.** `~/.config/wrx/items.json` lists the projects: name, clone folder, command that builds and
installs it. A default list is written on first run and can be edited. The kernel has no local clone: wrx compares the
installed version with the newest GitHub release and installs that.

**`wrx update [-y]`**, in order:

1. System and AUR packages (`yay -Syu`), as Ortiplex did.
2. Each project: fast-forward pull, then run its command if the clone's commit differs from the one last built.
   Projects without a remote are built from what is there.
3. The shell restarts if it changed. wrx rebuilds and reinstalls itself last.

A project that fails is reported and the rest still run. The end of the run lists what was updated, skipped and
failed, and the exit code is non-zero if anything failed.

**Safety.** Pulls are fast-forward only. A clone that has diverged, or whose uncommitted changes would be overwritten,
is skipped and named. Nothing is reset, stashed or deleted.

**`wrx rollback`** moves the shell clone back to the commit saved before the last update (`git reset --keep`, which
refuses rather than lose uncommitted work), rebuilds its helpers and restarts the shell. It covers the shell clone
only, not packages; snapshots cover the system.

**Cutover.** Hyprland binds and scripts that call `ortiplex` move to `wrx`. `ortiplexd` is disabled and `wrxd`
enabled. Ortiplex's config is copied to `~/.config/wrx/`. Existing named snapshots must still be listed by
`wrx snaps`. Ortiplex is removed only after wrx works.

## Left to the builder

File layout inside `wrx/`, how the update steps are split into functions, and the output wording.
