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
