#!/usr/bin/env bash
# Adds the PAM service the lock screen's fingerprint option uses: /etc/pam.d/wernix-fprint (it asks for sudo).
# Then enrol a finger with `fprintd-enroll` and switch "Fingerprint" on in Settings > Lock Screen.
# Undo: sudo rm /etc/pam.d/wernix-fprint
set -euo pipefail
here="$(cd "$(dirname "$0")" && pwd)"
command -v fprintd-enroll >/dev/null || { echo "fprintd is not installed (sudo pacman -S fprintd)" >&2; exit 1; }
sudo install -Dm644 "$here/pam.d/wernix-fprint" /etc/pam.d/wernix-fprint
echo "Installed /etc/pam.d/wernix-fprint. Enrol a finger:  fprintd-enroll"
