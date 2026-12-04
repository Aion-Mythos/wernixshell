# Lock screen

The lock screen is **off** until you turn it on in Settings > Power ("Lock screen (experimental)"). Even then it never
locks by itself. Lock it with:

```
qs -c wernixshell ipc call lock lock
```

or bind a key in `hyprland.lua`: `hl.bind("SUPER + L", hl.dsp.global("wernixshell:lock"))`, or use the "Lock now" button.
It checks your normal login password through PAM (the `login` service).

## If you get stuck on the lock screen

The lock is held by the shell. If the shell crashes while locked, Hyprland keeps the screen locked (you see a plain
colour). To get back in:

1. Switch to a text console (Ctrl+Alt+F3), log in, then run:
   ```
   loginctl unlock-session
   ```
   or start the shell again with `hyprctl --instance 0 dispatch exec "qs -c wernixshell -n -d"` and unlock it.
2. If Hyprland itself refuses a new lock client, run
   `hyprctl --instance 0 'keyword misc:allow_session_lock_restore 1'` from the console first.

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
