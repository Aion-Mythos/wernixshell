#!/usr/bin/env bash
# Brings the SDDM login screen in line with your shell: its colours, the current wallpaper and your face.
#   sudo bash packaging/sync-sddm.sh [user]         (the install script can also set it up to run by itself)
# The shell writes ~/.local/state/wernixshell/sddm-theme.conf whenever the theme changes. This script runs as root, so
# it reads every file of yours AS YOU (never as root) and only accepts known colour lines: nothing of yours can make it
# copy a file you could not read yourself.
set -euo pipefail
user="${1:-${SUDO_USER:-}}"
[[ -n $user ]] || { echo "usage: sudo $0 <user>" >&2; exit 1; }
home="$(getent passwd "$user" | cut -d: -f6)"
dest=/usr/share/sddm/themes/wernix
[[ -d $dest ]] || { echo "SDDM theme not installed: run packaging/install-boot-themes.sh first" >&2; exit 1; }
as_user() { sudo -u "$user" "$@"; }
state="$home/.local/state/wernixshell"

# The system's name and logo. This runs as root, so only plain characters are passed on.
os_field() {
  ( . "${OS_RELEASE:-/etc/os-release}"; v="${!1-}"; printf '%s' "$v" | tr -cd 'A-Za-z0-9 ._-' )
}

# Colours and the lock screen's look: only known lines with safe values (colours as hex, styles from a fixed list, numbers).
conf="$(mktemp)"; trap 'rm -f "$conf"' EXIT
styles='digital|stacked|analogMinimal|analogClassic|analogNumbered|wordEn|wordUr|posterSolid|posterOutline|posterSerif'
positions='topLeft|topCentre|topRight|centre|bottomLeft|bottomCentre|bottomRight'
{
  echo "[General]"
  as_user cat "$state/sddm-theme.conf" 2>/dev/null | grep -E "^(background|accent|text|clockInk)=#[0-9A-Fa-f]{6}([0-9A-Fa-f]{2})?$|^timeFormat=[A-Za-z: ]{1,12}$|^clockStyle=($styles)$|^clockPosition=($positions)$|^showDate=(true|false)$|^(clockScale|bgBlur|bgDim|bgGrain)=[0-9]{1,2}(\.[0-9]{1,3})?$" || true
  echo "blur=64"
  echo "osName=$(os_field NAME)"
} > "$conf"

rm -f "$dest"/oslogo.*
logo="$(os_field LOGO)"
for f in /usr/share/pixmaps/"$logo".{svg,png} /usr/share/icons/hicolor/scalable/apps/"$logo".svg; do
  if [[ -n $logo && -f $f ]]; then install -m 644 "$f" "$dest/oslogo.${f##*.}"; echo "osLogo=oslogo.${f##*.}" >> "$conf"; break; fi
done

# Wallpaper: the picture the lock screen uses (sddm-wallpaper.txt, written by the shell; an empty file = the plain colour),
# else the desktop wallpaper. A still image up to 50 MB (videos are skipped, the login screen then uses the plain colour).
if as_user test -f "$state/sddm-wallpaper.txt"; then
  wp="$(as_user head -n1 "$state/sddm-wallpaper.txt" 2>/dev/null || true)"
else
  wp="$(as_user cat "$state/wallpaper/path.txt" 2>/dev/null || true)"
fi
rm -f "$dest"/background.*
if [[ $wp =~ \.(jpe?g|png|webp)$ ]] && [[ $(as_user stat -c %s "$wp" 2>/dev/null || echo 999999999) -lt 52428800 ]]; then
  ext="${wp##*.}"; as_user cat "$wp" > "$dest/background.$ext" && echo "wallpaper=background.$ext" >> "$conf"
fi

# Face: ~/.face (or ~/.face.icon), up to 5 MB.
rm -f "$dest/face"
for f in "$home/.face" "$home/.face.icon"; do
  if [[ $(as_user stat -c %s "$f" 2>/dev/null || echo 999999999) -lt 5242880 ]]; then as_user cat "$f" > "$dest/face"; break; fi
done

install -m 644 "$conf" "$dest/theme.conf.user"        # the theme reads theme.conf.user over theme.conf
chmod 644 "$dest"/background.* "$dest/face" 2>/dev/null || true
rm -rf /var/lib/sddm/.cache/sddm-greeter-qt6 2>/dev/null || true
echo "SDDM theme synced for $user"
