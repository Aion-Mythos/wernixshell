#!/bin/sh
# Compiles the shaders of the wallpaper transitions. The .qsb files are committed, so only someone who changes a .frag
# needs this. qsb is in qt6-shadertools, on Arch at /usr/lib/qt6/bin/qsb. tests/wallpaper.test.mjs checks sources.sha256.
set -e
cd "$(dirname "$0")"
QSB=${QSB:-/usr/lib/qt6/bin/qsb}
for f in *.frag; do "$QSB" --glsl "100 es,120,150,300 es" --hlsl 50 --msl 12 -o "$f.qsb" "$f"; done
sha256sum ./*.frag ./*.qsb | sed 's| \./| |' > sources.sha256
