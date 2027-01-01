# Everything Wernix Shell needs

Run `bash packaging/wernix-doctor` to check this list on your machine; it prints the one `pacman` command that installs
what is missing. Package names are Arch Linux names (Arch, EndeavourOS, CachyOS, Manjaro...).

## Fonts and icons

Nothing to install: every font and the whole icon set are bundled in `assets/fonts` (JetBrainsMono Nerd Font,
CaskaydiaCove NF, Rubik, Hack, Noto Sans, Adwaita Sans, Material Symbols, IBM Plex, Montserrat and the display fonts).
Licences are in `licenses/`. Only Anurati (the poster clock's weekday) is not bundled; its free file is for personal use,
so install it yourself if you want it.

Urdu word clock (lock screen and desktop): Urdu is Arabic script, which none of the bundled Latin subsets cover. Qt falls
back to a system font: install `noto-fonts` (Noto Naskh Arabic, Noto Sans Arabic) and, for the traditional hanging
look, `noto-fonts-extra` or any package that ships "Noto Nastaliq Urdu". Without one the Urdu clock shows empty boxes;
the other clock styles are unaffected. (Package names are Arch's and may differ.)

## Must have (the shell does not start without these)

| Package | Why |
|---|---|
| `quickshell` 0.3 or newer | the runtime (it must be built with the Hyprland, Wayland session-lock, PAM, UPower, PipeWire, MPRIS, Notifications, Bluetooth, Networking and SystemTray modules, which the Arch package is) |
| `hyprland` 0.57 or newer, **Lua config** | the compositor; workspace clicks, screen-off and the global shortcuts use its Lua dispatchers |
| `qt6-declarative` | QtQuick, Shapes, Effects (blur), folder lists |
| `qt6-multimedia-ffmpeg` | video wallpapers |

## Needed for one function each

| Function | Package | What happens without it |
|---|---|---|
| Wi-Fi, network indicator, Network page | `networkmanager` (service running) | the page and indicator stay empty |
| VPN switch, VPN in Settings > Network | `networkmanager`, `systemd` (`busctl`), `glib2` (`gdbus`) | no VPN switch; without `gdbus` it does not notice what other programs change, nor why a connection failed |
| Bluetooth page | `bluez` (service `bluetooth` running), `bluez-utils` for pairing | the page stays empty; new devices do not pair |
| Volume, Sound page, bar volume | `pipewire`, `wireplumber` | no volume control |
| Battery indicator, battery popout | `upower` (service running) | no battery shown |
| Power profiles in the battery popout | `pbd` (in the Wernix Shell package); from a checkout, `power-profiles-daemon` works too | the profile buttons do nothing |
| Brightness slider, Display page | `brightnessctl` | no brightness control |
| Night light | `hyprsunset` | no line in quick settings; the Display page says to install it |
| Lock, sleep, restart, shut down | `systemd` | the actions do nothing |
| Lock before sleep, `loginctl lock-session` | `systemd`, `glib2` (`gdbus`) | the laptop sleeps unlocked |
| An app's own unread count on its icon | `systemd` (`busctl`) | the badge counts the app's notifications only |
| Lock screen password | `pam` (the `login` service) | the screen cannot unlock: keep a text console available the first time |
| Launcher calculator copy, clipboard, About "Copy" | `wl-clipboard` | copy buttons do nothing |
| Clipboard history (Super+V) | `cliphist`, plus autostart `wl-paste --watch cliphist store` | the history is empty |
| Weather, lyrics, location lookup | `curl` and an internet connection | no weather or lyrics |
| Wallpaper thumbnails in Settings | `ffmpeg` | the tiles stay blank (they still work) |
| Music visualiser on the desktop | `cava` | no bars |
| Dynamic theme (colours from the wallpaper) | `exts` (part of this repository, see below) and `ffmpeg` | the Dynamic theme is unavailable; the other themes work |
| Open folder, open links | `xdg-utils` | the buttons do nothing |
| Delete a wallpaper to the trash | `glib2` (`gio`) | the file is not deleted |
| Dark/light mode for GTK apps | `glib2` (`gsettings`) | only the shell changes mode |
| App icons in the launcher and notifications | `papirus-icon-theme` (any icon theme works) | generic icons |
| File search in Quick (Alt+Space) | `wernixd`, the file-index daemon (part of this repository and its package, see [quick.md](quick.md)) | Quick shows a hint and every other source keeps working |
| Reminders for tasks and calendar events, buttons (Open, Show in folder) after a capture | `libnotify` | no reminders unless Do Not Disturb is on; a short message after a capture |
| Emoji in Quick (`:fire`) | `noto-fonts-emoji` (any colour emoji font) | empty boxes instead of emoji |
| `>` commands in Quick, terminal apps (btop, vim...) in the launcher | a terminal: `kitty`, `foot`, `ghostty`, `alacritty`... | the command does not run |

## Optional

| What | Package |
|---|---|
| Terminal colours follow the theme | `kitty` and/or `ghostty` |
| GPU shown on the About page | `pciutils` |
| Your projects in the Work tab and in Quick | `git` |
| Local servers and the busiest programs in the Work tab | `iproute2`, `procps-ng` (part of every Arch system) |
| Screenshots in the capture menu | `grim`, `slurp`, and `wl-clipboard` to copy them |
| "Edit" on a new screenshot | `swappy` |
| Screen recording | `gpu-screen-recorder`, `slurp` |
| Picking a colour | `hyprpicker`, `wl-clipboard` |
| Copying text from the screen | `tesseract`, `tesseract-data-eng`, `grim`, `slurp`, `wl-clipboard`; one `tesseract-data-*` package for each other language, such as `tesseract-data-urd` |
| Your own Pictures and Videos folders for captures | `xdg-user-dirs` (without it `~/Pictures` and `~/Videos` are used) |
| The shell's sounds | `pipewire-audio` (`pw-play`) |
| Ejecting a USB drive from Quick | `udisks2` |
| OpenVPN connections, and adding `.ovpn` files (WireGuard needs nothing more) | `networkmanager-openvpn` |
| Changing a VPN connection in a window, and asking for its password | `nm-connection-editor`, `network-manager-applet` (`nm-applet`, started with the session) |
| Your phone in the bar and in Settings | `kdeconnect`, and the KDE Connect app on the phone; `sshfs` to browse its files. With a firewall, allow the ports 1714 to 1764, TCP and UDP |
| Wernix login screen | `sddm` (see `packaging/install-boot-themes.sh sddm`) |
| Wernix boot splash | `plymouth` (see `packaging/install-boot-themes.sh plymouth`) |
| Changing the shaders of the wallpaper transitions (`assets/shaders/compile.sh`) | `qt6-shadertools` |
| Rebuilding the Plymouth images | `librsvg`, `python-pillow` |

## One command for everything

```bash
sudo pacman -S --needed quickshell hyprland qt6-declarative qt6-multimedia-ffmpeg \
  networkmanager bluez bluez-utils pipewire wireplumber upower brightnessctl hyprsunset systemd pam \
  wl-clipboard cliphist curl ffmpeg cava xdg-utils libnotify glib2 papirus-icon-theme
sudo systemctl enable --now NetworkManager bluetooth upower
```

The Wernix Shell package includes `exts` (extended theme sampler). When you run the shell from a checkout, build it once (needs `rust`; `~/.local/bin`
must be on the `PATH`):

```bash
cargo install --locked --path exts --root ~/.local
cargo install --locked --path wernixd --root ~/.local    # file search, see wernixd/README.md
```

The package replaces `power-profiles-daemon` with its own daemon, which needs `sudo systemctl enable --now pbd`. A
checkout without the package needs `power-profiles-daemon` (or a built `pbd`) for the power profile buttons.

Not Arch? The same programs exist everywhere; use your system's package names. Quickshell and Hyprland 0.57 with a Lua
config are the hard requirements.
