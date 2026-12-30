# Lock screen

![Concept render](promo/lock-screen.mp4)

The lock screen is **off** until you turn it on in Settings > Lock Screen ("Lock screen (experimental)"). Lock it with:

```
qs -c wernixshell ipc call lock lock
```

or bind a key in `hyprland.lua`: `hl.bind("SUPER + L", hl.dsp.global("wernixshell:lock"))`, or use the "Lock now" button.
It checks your normal login password through PAM (the `login` service). A concept render of the look is in
[promo/lock-screen.html](promo/lock-screen.html) (open it in a browser; it is a mockup, not a screenshot).

## When it locks by itself

While the lock screen is on, it also locks:

- **Before sleep**, whatever starts it: closing the lid, the session menu, the idle timer, `systemctl suspend`, hibernate
  or `suspend-then-hibernate`. The shell holds the sleep back until the lock screen is up, for 4 seconds at most. You can
  see this as "Wernix Shell ... sleep ... delay" in `systemd-inhibit --list`.
- **When another program asks for it**: `loginctl lock-session` for your session.
- **After some time without input**, if you set one in Settings > Power.

A password or fingerprint that is accepted just as the laptop goes to sleep does not unlock it: enter it again after waking.
Closing the lid while "Absolute Awake" is on does not sleep, so it does not lock either. With the lock screen off, sleep works
without any of this. If the shell cannot check passwords (see below), it does not lock and does not hold the sleep back.

## Lock Screen Studio

Settings > Lock Screen has a live preview that stays at the top while you scroll, and every option below changes it
immediately. Each row has a small reset arrow when it differs from the default, and "Undo" appears after a change.

- **Presets**: Calm, Poster, Minimal and Info come built in. "Save current look" stores your own (export and import them
  as JSON). A preset covers clock, background, widgets and password style, never your account or fingerprint settings.
- **Clock gallery**: digital, stacked, analog (minimal, classic, numbered), word clock in English or Urdu (with
  "quarter past", "sava", "sarhe", "paune" and so on), and poster (solid, outline, serif). Choose position, size, colour
  role and font. The same clocks are available for the desktop clock.
- **Animations**: how it appears (blur, fade, none) and how it leaves (slide, dissolve, zoom, none). They follow the global
  animations switch, so reduced motion gives instant changes. The unlock animation can only fade the lock UI and clear
  the blur; the desktop itself is not drawn until the lock is released.
- **Background**: your wallpaper, a picture (yours or one bundled in `assets/wallpapers/`), or a plain colour, with blur,
  dim, vignette and film grain. The album art of the playing track can be used as the background.
- **Widgets**: media (with cover art and controls), battery, weather, date and notifications. Notification privacy is
  "hidden" (default), "count" or "previews". Previews can show private text on a locked screen, so they are opt-in.
- **Password field**: pill, underline or dots. A wrong password shakes the field. A Caps Lock warning is a guess from the
  letters you type and Shift, because Wayland does not let clients read the lock key state.
- **Profile**: avatar, greeting, display name and a short message.
- **Several monitors**: show the login on the primary monitor only (the others show clock and background) or on all.
- **Quick toggles** (off by default): Wi-Fi, Bluetooth, do not disturb and volume without unlocking.
- **Screensaver**: after a few idle minutes on the lock screen the UI dims to a slowly drifting clock; any key or mouse
  movement wakes it.
- **Fingerprint**: see below.

Wernix also has a first-run tour (Settings > About > Welcome tour, or `qs -c wernixshell ipc call onboarding open`).

## Matching login and boot screens

When a lock-screen look is chosen the shell writes `~/.config/wernixshell/sddm-theme.conf` and `sddm-wallpaper.txt`, and
`packaging/sync-sddm.sh` (run by the autosync service from `install-boot-themes.sh`) validates them and copies them into
the SDDM theme, so the login screen shows the same clock style, colours, blur and wallpaper. The Plymouth splash gets
the same background picture. The SDDM theme cannot read the shell's settings, which is why it works through these files.

## Bundled wallpapers

`assets/wallpapers/<theme>/` holds 63 pictures at 3840x2160 (about 21 MB): for each of Wernix, Multani, Foundry, Nightshade,
Jamun, Graphite and Verdigris, `aurora` (dark) and `hexagon` (the Wernix logo), `waves`, `shapes` and `glass` in a `-dark`
and a `-light` version. The pickers (Settings > Wallpapers, the lock background, the welcome tour) list the ones that match the
theme mode, and switching between dark and light swaps a bundled `-dark`/`-light` wallpaper for its twin. A picture chosen
as the lock background by path stays as it is. They are drawn by `python3 assets/wallpapers/generate.py` (needs numpy,
scipy and Pillow; `--theme`, `--style`, `--mode`, `--size`, `--format` options). See
[assets/wallpapers/README.md](../assets/wallpapers/README.md) for the design principles and
[promo/wallpapers-contact.jpg](promo/wallpapers-contact.jpg) for a contact sheet (and the blurred version next to it).

## Updates while locked

The shell normally reloads itself when one of its files changes. While the screen is locked it does not, because a reload
would release the lock. Files that changed meanwhile are used after the next change or restart of the shell.

## If you get stuck on the lock screen

The lock is held by the shell. If the shell crashes while locked, Hyprland keeps the screen locked (you see a plain
colour). To get back in:

1. Switch to a text console (Ctrl+Alt+F3), log in, then run:
   ```
   loginctl unlock-session
   ```
   or start the shell again with `hyprctl --instance 0 dispatch 'hl.dsp.exec_cmd("qs -c wernixshell -n -d")'` and unlock it.
2. If Hyprland itself refuses a new lock client, run
   `hyprctl --instance 0 'keyword misc:allow_session_lock_restore 1'` from the console first.

**"Not locked: This shell cannot check passwords"**: the shell was started from an app that forbids new privileges (some
sandboxed apps do, and everything started from them inherits it). PAM then rejects even the right password, and three tries
block the account for a while, also for `sudo` and the console. So the shell refuses to lock. Restart it from Hyprland:

```
qs -c wernixshell kill; sleep 2; hyprctl dispatch 'hl.dsp.exec_cmd("qs -c wernixshell -n -d")'
```

Test it for the first time with a text console already open and logged in, so you can always get out.

## Fingerprint (optional)

The password always works. Fingerprint is an extra, off by default, and it fails quietly if anything is missing.

1. Install fprintd and enrol a finger: `sudo pacman -S fprintd`, then `fprintd-enroll`.
2. Add the PAM service the lock screen uses for it (the Arch package already ships it):
   `bash packaging/install-fprint.sh` (copies `packaging/pam.d/wernix-fprint` to `/etc/pam.d/`).
3. Turn on "Fingerprint" in Settings > Lock Screen.

The lock screen then also listens for the reader: a match unlocks, a miss tries again a few times and then tells you to
use the password. It does not touch the `login` service the password goes through. If fprintd, the service file or an
enrolled finger is missing, the option does nothing. Remove it with `sudo rm /etc/pam.d/wernix-fprint`.
