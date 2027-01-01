#!/bin/sh
# Adds a VPN connection from the WireGuard or OpenVPN file $1 to NetworkManager, switched off. Prints "uuid ..." and
# "commands ...": the names of the commands in the file, which NetworkManager leaves out. Nothing else of the file is printed.
# "stays" instead of the commands: it was added, but could be neither switched off for good nor removed. "taken" (exit 3): see below.
trap '' PIPE        # the shell may be gone before this is done
file=$1
has() { grep -qiE "$1" -- "$file"; }
if has '^[[:space:]]*\[[[:space:]]*Interface[[:space:]]*\]'; then
    type=wireguard; commands='^[[:space:]]*(PreUp|PostUp|PreDown|PostDown)[[:space:]]*='
else
    type=openvpn; commands='^[[:space:]]*(up|down|route-up|route-pre-down|ipchange|plugin|tls-verify)[[:space:]]'
    # The plugin writes the keys in the file to files named after it, also over those of another connection.
    name=${file##*/}; name=${name%.*}
    for key in ca cert key pkcs12 extra-certs crl-verify tls-crypt tls-crypt-v2 tls-auth secret; do
        if [ -e "$HOME/.cert/nm-openvpn/$name-$key.pem" ]; then echo taken; exit 3; fi
    done
fi
out=$(nmcli -w 20 connection import type "$type" file "$file") || exit 1
uuid=$(printf '%s\n' "$out" | sed -n 's/.*(\([0-9a-f-]\{36\}\)) successfully added\.$/\1/p' | tail -n 1)
[ -n "$uuid" ] || exit 1
# NetworkManager connects a new WireGuard connection by itself, now and at every start: switch that off, and drop it if it was
# faster. Without that permission the connection does not stay.
stays=
if ! nmcli -w 20 connection modify uuid "$uuid" connection.autoconnect no; then
    nmcli -w 20 connection delete uuid "$uuid" >/dev/null && exit 1
    stays=yes
fi
nmcli -w 10 connection down uuid "$uuid" >/dev/null 2>&1
echo "uuid $uuid"
if [ "$stays" ]; then echo stays; exit 0; fi
echo "commands $(grep -oiE "$commands" -- "$file" | tr -d '= \t' | sort -u | tr '\n' ' ')"
