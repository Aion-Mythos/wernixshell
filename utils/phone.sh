#!/bin/sh
# Talks to KDE Connect's daemon (org.kde.kdeconnect on the session bus) for services/Phone.qml. Ids, paths and addresses
# only ever arrive here as arguments.   phone.sh read yes|no   phone.sh ring|clipboard|pair|refuse|unpair|browse|folder <id>
#   phone.sh accept <id> <the key on the screen>   phone.sh send <id> [<path> <address>]...   phone.sh search
# Only "read yes" and "search" may start the daemon. The rest is for a phone that is there, so it runs already.
base=/modules/kdeconnect; name=org.kde.kdeconnect; start=no; wait=5; what=$1; id=$2
bus() { busctl --user --json=short --auto-start=$start --timeout=$wait -- "$@"; }
device() { sub=$1; shift; bus call $name "$base/devices/$id${sub:+/$sub}" "$name.device${sub:+.$sub}" "$@"; }
all() { bus call $name "$base/devices/$id${1:+/$1}" org.freedesktop.DBus.Properties GetAll s "$name.device${1:+.$1}" 2>/dev/null; }
# "<what> <id> <answer>" on one line, unless there is no answer or it is far too long
say() { read -r answer; [ -n "$answer" ] && [ ${#answer} -le 65536 ] && printf '%s %s %s\n' "$1" "$2" "$answer"; }

case $what in
read)
    start=$2; [ "$start" = no ] || wait=20        # it may have to start first
    case $(bus call org.freedesktop.DBus / org.freedesktop.DBus ListActivatableNames; bus call org.freedesktop.DBus / org.freedesktop.DBus NameHasOwner s $name) in
        *"\"$name\""*|*true*) echo "installed - 1" ;;
        *) exit 0 ;;
    esac
    ids=$(bus call $name $base $name.daemon devices bb false false 2>/dev/null) || exit 0
    wait=5; echo "running - 1"
    bus call $name $base $name.daemon announcedName 2>/dev/null | say name -
    printf '%s' "$ids" | sed 's/.*"data":\[//' | tr '"' '\n' | grep -xE '[A-Za-z0-9_]{1,64}' | head -n 30 | while read -r id; do
        echo "expect $id 1"
        all "" | say device "$id"
        plugins=$(device "" loadedPlugins 2>/dev/null </dev/null)
        printf '%s\n' "$plugins" | say plugins "$id"
        case $plugins in *'"kdeconnect_battery"'*) all battery | say battery "$id" ;; esac
        case $plugins in *'"kdeconnect_connectivity_report"'*) all connectivity_report | say signal "$id" ;; esac
    done
    echo "end - 1"; exit 0 ;;
search) start=yes; bus call $name $base $name.daemon forceOnNetworkChange >/dev/null; exit ;;
esac

case $id in ''|*[!A-Za-z0-9_]*) echo "There is no such phone." >&2; exit 2 ;; esac
case $what in
ring) device findmyphone ring >/dev/null ;;
clipboard) device clipboard sendClipboard >/dev/null ;;
pair)
    # requestPairing also says yes to a phone that asked first. That must be a click of its own, with the key in sight.
    case $(bus get-property $name "$base/devices/$id" $name.device pairState) in
        *'"data":0'*) device "" requestPairing >/dev/null ;;
        *'"data":1'*) echo "It was asked already. Accept on the device." >&2; exit 3 ;;
        *'"data":2'*) echo "It asks to pair already. Compare the key." >&2; exit 3 ;;
        *'"data":3'*) echo "It is paired already." >&2; exit 3 ;;
        *) exit 3 ;;
    esac ;;
accept)
    # Only the request that was on the screen: another one may have taken its place.
    key=$(printf %s "$3" | tr -d ' ' | tr a-z A-Z)
    now=$(bus get-property $name "$base/devices/$id" $name.device pairState verificationKey | tr a-z A-Z)
    case $key in ''|*[!0-9A-F]*) exit 2 ;; esac
    case $now in
        *'"DATA":2'*"\"$key\""*) device "" acceptPairing >/dev/null ;;
        *'"DATA":2'*) echo "It asks with another key now. Compare it again." >&2; exit 3 ;;
        *'"DATA":3'*) ;;                  # a second click: it is paired
        *) echo "It does not ask any more." >&2; exit 3 ;;
    esac ;;
refuse) device "" cancelPairing >/dev/null ;;
unpair) device "" unpair >/dev/null ;;
send)
    shift 2; n=$(($# / 2)); count=0
    while [ $n -gt 0 ]; do
        path=$1; address=$2; shift 2; n=$((n - 1))
        if [ -f "$path" ] && [ -r "$path" ] && [ -n "$address" ]; then set -- "$@" "$address"; count=$((count + 1)); fi
    done
    [ $count -gt 0 ] || { echo "There is no file to send." >&2; exit 2; }
    device share shareUrls as $count "$@" >/dev/null && echo $count ;;
browse)
    command -v sshfs >/dev/null || { echo "Install the package sshfs to see the files of the phone." >&2; exit 4; }
    at="${XDG_RUNTIME_DIR:?}/$id"
    wait=15; mounted=$(device sftp mountAndWait); wait=5        # it tries for 10 seconds itself
    case $mounted in
        *true*) ;;
        *) device sftp getMountError | sed 's/.*"data":\["//; s/"\]}$//' >&2; exit 5 ;;
    esac
    case $(device sftp mountPoint) in *"[\"$at\"]"*) ;; *) echo "The phone's files are in an unexpected place." >&2; exit 5 ;; esac
    n=0; until timeout 2 mountpoint -q "$at"; do n=$((n + 1)); [ $n -lt 24 ] || { echo "The phone did not open its files. Is the screen unlocked?" >&2; exit 5; }; sleep 0.25; done
    # The daemon names the phone's folders. The phone made them up, so only one inside the mount counts, the shortest.
    go=$(device sftp getDirectories | grep -oE '"/[^"\\]*":\{' | sed 's/^"//; s/":{$//' | awk '{ print length($0) "\t" $0 }' | sort -n | cut -f2- | while read -r dir; do
        case $(timeout 5 realpath -e -- "$dir" 2>/dev/null) in "$at"|"$at"/*) printf '%s' "$dir"; break ;; esac
    done)
    setsid -f xdg-open "${go:-$at}" >/dev/null 2>&1 ;;
folder)
    printf 'downloads=%s\n' "$(xdg-user-dir DOWNLOAD 2>/dev/null)"
    head -c 4096 "${XDG_CONFIG_HOME:-$HOME/.config}/kdeconnect/$id/kdeconnect_share/config" 2>/dev/null; exit 0 ;;
*) exit 2 ;;
esac
