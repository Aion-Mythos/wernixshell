# Everything Wernix Shell needs

Run `bash packaging/wernix-doctor` to check this list on your machine; it prints the one `pacman` command that installs
what is missing. Package names are Arch Linux names (Arch, EndeavourOS, CachyOS, Manjaro...).

## Must have (the shell does not start without these)

| Package | Why |
|---|---|
| `quickshell` 0.3 or newer | the runtime (it must be built with the Hyprland, Wayland session-lock, PAM, UPower, PipeWire, MPRIS, Notifications, Bluetooth, Networking and SystemTray modules, which the Arch package is) |
| `hyprland` 0.57 or newer, **Lua config** | the compositor; workspace clicks, screen-off and the global shortcuts use its Lua dispatchers |
| `qt6-declarative` | QtQuick, Shapes, Effects (blur), folder lists |
| `qt6-multimedia-ffmpeg` | video wallpapers |
| `ttf-material-symbols-variable` | **every icon** (without it you see empty boxes) |
| `ttf-jetbrains-mono-nerd`, `ttf-rubik-vf`, `ttf-cascadia-code-nerd` | the default UI, clock and monospace fonts (you can pick others in Settings > Fonts; Wernix bundles IBM Plex Sans, Montserrat, Syncopate, Instrument Serif and a set of clock fonts) |
| `fontconfig` | font lookup |

## Needed for one function each

| Function | Package | What happens without it |
|---|---|---|
| Wi-Fi, network indicator, Network page | `networkmanager` (service running) | the page and indicator stay empty |
| Bluetooth page | `bluez` (service `bluetooth` running) | the page stays empty |
| Volume, Sound page, bar volume | `pipewire`, `wireplumber` | no volume control |
| Battery indicator, battery popout | `upower` (service running) | no battery shown |
| Power profiles in the battery popout | `power-profiles-daemon` | the profile buttons do nothing |
| Brightness slider, Display page | `brightnessctl` | no brightness control |
| Lock, sleep, restart, shut down | `systemd` | the actions do nothing |
| Lock screen password | `pam` (the `login` service) | the screen cannot unlock: keep a text console available the first time |
| Launcher calculator copy, clipboard, About "Copy" | `wl-clipboard` | copy buttons do nothing |
| Clipboard history (Super+V) | `cliphist`, plus autostart `wl-paste --watch cliphist store` | the history is empty |
| Weather, lyrics, location lookup | `curl` and an internet connection | no weather or lyrics |
| Thumbnails of video wallpapers | `ffmpeg` | video tiles show no preview |
| Music visualiser on the desktop | `cava` | no bars |
| Dynamic theme (colours from the wallpaper) | `matugen` | the Dynamic theme is unavailable; the other themes work |
| Open folder, open links | `xdg-utils` | the buttons do nothing |
| Delete a wallpaper to the trash | `glib2` (`gio`) | the file is not deleted |
| Dark/light mode for GTK apps | `glib2` (`gsettings`) | only the shell changes mode |
| App icons in the launcher and notifications | `papirus-icon-theme` (any icon theme works) | generic icons |

## Optional

| What | Package |
|---|---|
| Terminal colours follow the theme | `kitty` and/or `ghostty` |
| GPU shown on the About page | `pciutils` |
| Wernix login screen | `sddm` (see `packaging/install-boot-themes.sh sddm`) |
| Wernix boot splash | `plymouth` (see `packaging/install-boot-themes.sh plymouth`) |
| Rebuilding the Plymouth images | `librsvg`, `python-pillow` |

## One command for everything

```bash
sudo pacman -S --needed quickshell hyprland qt6-declarative qt6-multimedia-ffmpeg fontconfig \
  ttf-material-symbols-variable ttf-jetbrains-mono-nerd ttf-rubik-vf ttf-cascadia-code-nerd \
  networkmanager bluez pipewire wireplumber upower power-profiles-daemon brightnessctl systemd pam \
  wl-clipboard cliphist curl ffmpeg cava matugen xdg-utils glib2 papirus-icon-theme
sudo systemctl enable --now NetworkManager bluetooth upower
```

`matugen` may be in the AUR on some Arch-based systems. Services such as `power-profiles-daemon` also need
`sudo systemctl enable --now power-profiles-daemon`.

Not Arch? The same programs exist everywhere; use your system's package names. Quickshell and Hyprland 0.57 with a Lua
config are the hard requirements.
