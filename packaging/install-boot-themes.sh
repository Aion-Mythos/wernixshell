#!/usr/bin/env bash
# Installs the Wernix OS login screen (SDDM) and boot splash (Plymouth). Run it as yourself; it uses sudo for the
# system folders:   bash packaging/install-boot-themes.sh [sddm|plymouth|all|autosync]
# Undo: sudo plymouth-set-default-theme -R bgrt ; sudo rm /etc/sddm.conf.d/wernix.conf
set -euo pipefail
here="$(cd "$(dirname "$0")" && pwd)"
what="${1:-all}"

if [[ $what == sddm || $what == all ]]; then
  # The greeter runs as the sddm user and cannot read your home, so the wallpaper is copied (and shrunk) into the theme.
  wp="$(cat "$HOME/.local/state/wernixshell/wallpaper/path.txt" 2>/dev/null || true)"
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
  sudo rm -rf /usr/share/plymouth/themes/wernix
  sudo cp -r "$here/plymouth/wernix" /usr/share/plymouth/themes/wernix
  # -R rebuilds the initramfs, which is what puts the splash into the boot (the "plymouth" hook is already in mkinitcpio.conf).
  sudo plymouth-set-default-theme -R wernix
  echo "Plymouth theme installed. It shows on the next boot."
fi

# autosync: runs sync-sddm.sh by itself when the shell writes new login colours or you change the wallpaper.
if [[ $what == autosync ]]; then
  sudo install -m 755 "$here/sync-sddm.sh" /usr/local/bin/wernix-sddm-sync
  state="$HOME/.local/state/wernixshell"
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
[Install]
WantedBy=multi-user.target
UNIT
  sudo systemctl daemon-reload
  sudo systemctl enable --now wernix-sddm-sync.path
  echo "Autosync on. Turn it off: sudo systemctl disable --now wernix-sddm-sync.path"
fi
