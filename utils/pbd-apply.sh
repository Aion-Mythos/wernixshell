#!/bin/sh
# Writes the pbd.toml given as $1: checked by pbd first, then installed as root (polkit asks for the password) and reloaded.
f=$(mktemp) || exit 1
trap 'rm -f "$f"' EXIT
printf %s "$1" > "$f"
pbd --check-config --config "$f" || exit 1
pkexec sh -c 'install -m644 "$1" /etc/pbd/pbd.toml && systemctl try-reload-or-restart pbd.service' sh "$f"
