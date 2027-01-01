#!/bin/sh
# Adds a VPN connection from the WireGuard or OpenVPN file $1 to NetworkManager, switched off. Prints "uuid ..." and
# "commands ...": the names of the commands in the file, which NetworkManager leaves out. Nothing else of the file is printed.
file=$1
has() { grep -qiE "$1" -- "$file"; }
if has '^[[:space:]]*\[[[:space:]]*Interface[[:space:]]*\]'; then
    type=wireguard; commands='^[[:space:]]*(PreUp|PostUp|PreDown|PostDown)[[:space:]]*='
else
    type=openvpn; commands='^[[:space:]]*(up|down|route-up|route-pre-down|ipchange|plugin|tls-verify)[[:space:]]'
fi
out=$(nmcli -w 20 connection import type "$type" file "$file") || exit 1
uuid=$(printf '%s\n' "$out" | sed -n 's/.*(\([0-9a-f-]\{36\}\)) successfully added\.$/\1/p' | tail -n 1)
[ -n "$uuid" ] || exit 1
# NetworkManager connects a new WireGuard connection by itself, now and at every start: switch that off, and drop it if it was
# faster. Without that permission the connection does not stay.
nmcli -w 20 connection modify uuid "$uuid" connection.autoconnect no || { nmcli -w 20 connection delete uuid "$uuid" >/dev/null; exit 1; }
nmcli -w 10 connection down uuid "$uuid" >/dev/null 2>&1
found=$(grep -oiE "$commands" -- "$file" | tr -d '= \t' | sort -u | tr '\n' ' ')
printf 'uuid %s\ncommands %s\n' "$uuid" "$found"
