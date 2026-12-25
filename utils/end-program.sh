#!/bin/sh
# end-program.sh <name> <pid>...: ask these processes to close, but only those that are still yours and still have that name.
name=$1; shift
for pid; do
    case $pid in ''|*[!0-9]*) continue ;; esac
    [ -O "/proc/$pid" ] && [ "$(cat "/proc/$pid/comm" 2>/dev/null)" = "$name" ] && kill -TERM "$pid"
done
exit 0
