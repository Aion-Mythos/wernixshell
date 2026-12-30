#!/usr/bin/env bash
# Installs the Wernix Shell login screen (SDDM) and boot splash (Plymouth). Run it as yourself; it uses sudo for the
# system folders:   bash packaging/install-boot-themes.sh [sddm|plymouth|all|autosync]
# Undo: sudo plymouth-set-default-theme -R bgrt ; sudo rm /etc/sddm.conf.d/wernix.conf
set -euo pipefail
here="$(cd "$(dirname "$0")" && pwd)"
what="${1:-all}"
state="$HOME/.local/state/wernixshell"

# The picture the lock screen uses (the shell writes its path to sddm-wallpaper.txt), else the desktop wallpaper.
pick_wallpaper() {
  if [[ -f $state/sddm-wallpaper.txt ]]; then head -n1 "$state/sddm-wallpaper.txt"; else cat "$state/wallpaper/path.txt" 2>/dev/null || true; fi
}

if [[ $what == sddm || $what == all ]]; then
  command -v sddm >/dev/null || echo "Note: sddm is not installed; the theme shows once it is (sudo pacman -S sddm; sudo systemctl enable sddm)."
  # The greeter runs as the sddm user and cannot read your home, so the wallpaper is copied (and shrunk) into the theme.
  wp="$(pick_wallpaper)"
  tmp="$(mktemp -d)"; cp -rL "$here/sddm/wernix" "$tmp/wernix"
  if [[ -f $wp ]] && python3 -c "import PIL" 2>/dev/null; then
    python3 - "$wp" "$tmp/wernix/background.jpg" <<'PY'
import sys
from PIL import Image
im = Image.open(sys.argv[1]).convert("RGB"); im.thumbnail((1920, 1080)); im.save(sys.argv[2], quality=85)
PY
  fi
  sudo rm -rf /usr/share/sddm/themes/wernix
  sudo cp -r "$tmp/wernix" /usr/share/sddm/themes/wernix
  sudo install -d /etc/sddm.conf.d
  printf '[Theme]\nCurrent=wernix\n' | sudo tee /etc/sddm.conf.d/wernix.conf >/dev/null
  rm -rf "$tmp"
  sudo bash "$here/sync-sddm.sh" "$USER"      # colours, wallpaper and face from your shell
  echo "SDDM theme installed. Preview without logging out: sddm-greeter-qt6 --test-mode --theme /usr/share/sddm/themes/wernix"
fi

if [[ $what == plymouth || $what == all ]]; then
  # The splash sits on the same picture as the lock screen and login screen, blurred and dimmed (bg.png). Without a
  # picture (or without Pillow) the theme keeps its plain dark bg.png.
  command -v plymouth-set-default-theme >/dev/null || { echo "plymouth is not installed: sudo pacman -S plymouth" >&2; exit 1; }
  ptmp="$(mktemp -d)"; cp -r "$here/plymouth/wernix" "$ptmp/wernix"
  osname="$( . /etc/os-release; printf '%s' "${NAME:-Linux}" | tr -cd 'A-Za-z0-9 ._-' )"
  sed -i "s/@OSNAME@/$osname/" "$ptmp/wernix/wernix.script"
  pwp="$(pick_wallpaper)"
  if [[ -f $pwp && $pwp =~ \.(jpe?g|png|webp)$ ]] && python3 -c "import PIL" 2>/dev/null; then
    python3 - "$pwp" "$ptmp/wernix/bg.png" <<'PY' || true
import sys
from PIL import Image, ImageFilter, ImageEnhance
im = Image.open(sys.argv[1]).convert("RGB"); im.thumbnail((960, 540))
im = ImageEnhance.Brightness(im.filter(ImageFilter.GaussianBlur(14))).enhance(0.4); im.save(sys.argv[2], optimize=True)
PY
  fi
  sudo rm -rf /usr/share/plymouth/themes/wernix
  sudo cp -r "$ptmp/wernix" /usr/share/plymouth/themes/wernix
  rm -rf "$ptmp"
  # -R rebuilds the initramfs, which is what puts the splash into the boot.
  sudo plymouth-set-default-theme -R wernix
  echo "Plymouth theme installed. It shows on the next boot."
  if ! grep -qsE '^HOOKS=.*\bplymouth\b' /etc/mkinitcpio.conf /etc/mkinitcpio.conf.d/*.conf; then
    echo "For the splash to appear, add 'plymouth' to HOOKS in /etc/mkinitcpio.conf (after 'udev' or 'systemd'), add 'splash quiet'"
    echo "to the kernel command line, then run: sudo mkinitcpio -P"
  fi
fi

# autosync: runs sync-sddm.sh by itself when the shell writes new login colours or you change the wallpaper.
if [[ $what == autosync ]]; then
  sudo install -m 755 "$here/sync-sddm.sh" /usr/local/bin/wernix-sddm-sync
  sudo tee /etc/systemd/system/wernix-sddm-sync.service >/dev/null <<UNIT
[Unit]
Description=Sync the Wernix login screen with the shell theme
[Service]
Type=oneshot
ExecStart=/usr/local/bin/wernix-sddm-sync $USER
UNIT
  sudo tee /etc/systemd/system/wernix-sddm-sync.path >/dev/null <<UNIT
[Unit]
Description=Watch the Wernix shell theme and wallpaper
[Path]
PathChanged=$state/sddm-theme.conf
PathChanged=$state/wallpaper/path.txt
PathChanged=$state/sddm-wallpaper.txt
[Install]
WantedBy=multi-user.target
UNIT
  sudo systemctl daemon-reload
  sudo systemctl enable --now wernix-sddm-sync.path
  echo "Autosync on. Turn it off: sudo systemctl disable --now wernix-sddm-sync.path"
fi
