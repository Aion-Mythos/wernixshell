# wrx guide

`wrx` is the system manager that comes with Wernix Shell. It installs and removes packages, takes btrfs snapshots and
updates the shell and your projects. It runs in a terminal, on Arch Linux.

## Before you start

You need:

- `yay` and `pacman`, for packages
- `git`, for `update` and `rollback`
- `polkit` and a polkit agent in your desktop session, for the password prompts
- a btrfs root mounted from a named subvolume (such as `@`), for `snap` and `fallback`
- your user in the `wheel` group, to talk to the daemon

See [Passwords](#passwords) for what the daemon asks before it acts.

## Build and install

The usual way is the `wernixshell` package, which holds `wrx` and everything else. From the repository root:

```bash
bash packaging/build-package.sh
sudo pacman -U "$(ls -t dist/wernixshell-*.pkg.tar.zst | head -1)"
sudo systemctl enable --now wrxd
```

`wrx/packaging/PKGBUILD` is not an install route. It only moves older installs to the single package.

To build `wrx` alone, for development:

```bash
cd wrx
cargo build --release --locked      # binary: target/release/wrx
```

A `wrx` built like this has no daemon unless one is installed. Without the daemon, package commands use `yay` and
`sudo` as usual, and `snap`, `snaps`, `fallback` and `letmeripp` do not work.

## Run the tests

```bash
cargo test --locked
cargo clippy --locked --all-targets -- -D warnings
```

Run them as a normal user. As root, the test `daemon_does_not_need_home` fails, and on a machine with a `wheel` group
it would start a real daemon and not return.

## Packages

Run `wrx` as yourself, not with `sudo`. It refuses to run as root.

| Command | What it does |
|---|---|
| `wrx install [-y] <pkg>...` | Install from the repositories or the AUR |
| `wrx remove [-y] <pkg>...` | Remove packages, their unused dependencies and their config files (`yay -Rns`) |
| `wrx search <term>` | Search the repositories and the AUR |
| `wrx get` | List the bundles |
| `wrx get plasma` | Install KDE Plasma and SDDM |
| `wrx get dev`, `media`, `creator`, `laptop` | Other bundles |

`-y` skips the confirmation. It does not skip the password: see [Passwords](#passwords).

## More package commands

| Command | What it does |
|---|---|
| `wrx info <pkg>` | Details from the repositories or the AUR |
| `wrx why <pkg>` | Why it is installed and what needs it |
| `wrx owns <file or command>` | Which package it came from |
| `wrx big` | The 20 largest packages |
| `wrx log` | Recent installs, removals and upgrades |
| `wrx undo` | Reverse the last install or removal (not upgrades) |
| `wrx clean` | Unused packages, old package files, AUR build files |
| `wrx try <pkg>` | Install it, open a shell, remove it when you type `exit` |
| `wrx hold <pkg>` / `unhold` | Leave it out of `wrx update`. Arch does not support partial upgrades |
| `wrx update --check` | List waiting updates and change nothing |
| `wrx shell restart\|stop\|log` | Control Wernix Shell. Refuses to stop it while the screen is locked |
| `wrx services` | Whether the Wernix daemons are running |
| `wrx boot` | Slowest and failed services |

An update warns about low disk space or battery first, and lists new `.pacnew` files and a needed restart after.

## The Packages window

Wernix Shell has a window for `wrx`: search, install, remove, update and snapshots. In the launcher, type `>Packages`.
You can also open it with:

```bash
qs -c wernixshell ipc call wrx toggle
```

or bind a key in Hyprland: `hl.bind("SUPER + P", hl.dsp.global("wernixshell:packages"))`. It needs the `wrxd` helper
and a polkit agent for the password prompts. Remove and going back to a snapshot are held down, not clicked.
"Update everything" opens a terminal.

## Update

```bash
wrx update        # asks before changing things
wrx update -y     # answers for you
```

The order is:

1. Repository packages. If this fails, the update stops here.
2. AUR packages. A failure is reported and the update goes on.
3. Your projects: a fast-forward pull, then a build if there is a commit that was not built yet.
4. The `wernixshell` package.
5. A shell restart, if the shell changed and the screen is not locked.

At the end, `wrx` lists what was updated, skipped and failed. The exit code is non-zero if anything failed. It skips a
clone that has diverged, is not on a branch, or has local changes that the pull would overwrite.

After the package is updated, restart the daemons:

```bash
sudo systemctl restart wrxd
systemctl --user try-restart wernixd wernix-monitor-record
```

For the first switch from the old separate packages, run `wrx update` without `-y`, so that you can confirm the
replacements.

### Your project list

`~/.config/wrx/items.json` is written on the first run. It holds only the default clones that exist on your machine:

| Name | Folder |
|---|---|
| `wernixshell` | `~/code/wernixshell` |
| `oyster` | `~/Projects/oyster` |
| `extilon` | `~/Projects/extilon` |
| `package` | `~/code/wernixshell` |

If your clones are somewhere else, edit the file, or delete it after moving them so that it is written again.

```json
[
  { "name": "myproject", "dir": "~/code/myproject", "install": "make install", "restart_shell": false }
]
```

`install` runs with `sh` inside `dir`. `$noconfirm` is `--noconfirm` under `wrx update -y`, and empty otherwise.
**These commands run as you, so only add projects that you trust.** An update builds whatever the pull brought in.

## Roll back the shell

```bash
wrx rollback
```

This puts the shell's clone back on the commit it had before the last update, rebuilds and restarts the shell. It does
not roll back system packages. It refuses if you have made commits since the update, or if it would lose uncommitted
work.

## Snapshots

```bash
wrx snap before-drivers      # take a snapshot
wrx snaps                    # list them
wrx fallback before-drivers  # use it from the next boot
sudo reboot
```

- A name is 1 to 64 characters of `A-Z a-z 0-9 . _ -`, and does not start with `.` or `-`.
- A snapshot holds the root subvolume, plus a copy of the kernel, initramfs and microcode files from `/boot`.
- Other subvolumes, such as a separate `/home`, are **not** included.
- `fallback` writes the saved kernel files back to `/boot` at once, so reboot soon after.
- Your bootloader and `fstab` must mount the root by name (`subvol=@`), not by `subvolid`, or the switch has no effect.
- The previous root is kept as `@.before-<name>-<timestamp>`.

```bash
wrx snaps --size                        # space each one takes
wrx diff before-drivers                 # packages changed since
wrx restore before-drivers /etc/fstab   # one file back; the current one is kept beside it
wrx unsnap before-drivers               # delete it
```

`wrx update` takes a snapshot named `auto-<date>` first and keeps the last five. Names starting `auto-` are reserved.

Old roots left by `fallback` are not deleted by `wrx`, so they take up space. To remove one by hand:

```bash
sudo mount -o subvolid=5 /dev/<root-device> /mnt
ls /mnt /mnt/@snapshots
sudo btrfs subvolume delete /mnt/@.before-<name>-<timestamp>
sudo umount /mnt
```

## Gaming setup

```bash
wrx letmeripp          # Intel or AMD drivers as found
wrx letmeripp -sn      # also the NVIDIA drivers
```

It finds your GPUs, takes a snapshot, then installs Steam, the Vulkan loaders, the drivers for your hardware, Prism
Launcher, GZDoom and Freedoom. `-y` skips the confirmation.

If Steam is not in the synced repositories, it enables `multilib` in `/etc/pacman.conf` (with a backup beside it) and
stops. Run `wrx update`, then `wrx letmeripp` again.

The `-sn` drivers are built with DKMS, so install the headers for your kernel first.

## Passwords

The `wrxd` daemon runs as root and accepts requests from members of `wheel`. polkit asks for an administrator password
before anything that changes the system:

| What | polkit action | Password remembered |
|---|---|---|
| Install from the repositories | `org.wrx.install` | briefly |
| Install a package file, including AUR builds | `org.wrx.install-file` | briefly |
| Update the system | `org.wrx.update` | briefly |
| Take a snapshot | `org.wrx.snapshot` | briefly |
| Remove packages | `org.wrx.remove` | no |
| Boot into a snapshot | `org.wrx.fallback` | no |
| Enable `multilib` | `org.wrx.multilib` | no |

Listing snapshots, searching and the AUR IPv4 route ask for nothing. "Briefly" is polkit's `auth_admin_keep`, about five
minutes for related processes, so one command can still ask more than once. The prompts need a polkit agent: your
desktop's, or on a console, run `pkttyagent --process $$ &` first.

Approving an AUR package lets it run commands as root, so read its `PKGBUILD` first.

## Other behaviour to know

With the daemon running, `install`, `search`, `update`, `get <bundle>` and `letmeripp` block the IPv6 addresses of
`aur.archlinux.org` with blackhole routes, so that `yay` uses IPv4. This works around a fault on one network, but it
happens on every machine. The routes last until reboot. To see them:

```bash
ip -6 route show type blackhole
```

## Troubleshooting

| Message | What to do |
|---|---|
| `don't run wrx as root` | Run it without `sudo` |
| `cannot reach the wrx daemon` | `sudo systemctl enable --now wrxd`; check that you are in `wheel` |
| `needs the wrx daemon` | The same |
| `group 'wheel' not found` | Create the group and add your user, then restart `wrxd` |
| `root is not a btrfs subvolume` | Snapshots need a btrfs root |
| `nothing to roll back` | No update has moved the shell yet |
| `not authorized for org.wrx...` | Give the password; check that a polkit agent is running |
| `git would lose uncommitted work` | Commit or stash your changes, then retry |

Daemon log: `journalctl -u wrxd`. All commands: `wrx cheat`.
