#!/bin/sh
# Prints one line for each git project directly inside the given folders: path, branch, changed files and commits to
# push, separated by tabs. Used by services/Work.qml.
export GIT_OPTIONAL_LOCKS=0     # only look: never get in the way of a git command that runs elsewhere
for root in "$@"; do for d in "$root"/*/; do
    [ -e "$d.git" ] || continue
    timeout 5 git -C "$d" status --porcelain=v2 --branch 2>/dev/null | P="${d%/}" awk 'BEGIN { OFS = "\t"; a = 0 }
        /^# branch.head/ { b = $3 } /^# branch.ab/ { a = $3 + 0 } !/^#/ { n++ } END { if (b != "") print ENVIRON["P"], b, n + 0, a }'
done; done
