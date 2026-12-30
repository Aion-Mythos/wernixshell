#!/usr/bin/env bash
# Builds the pacman package from this checkout (no GitHub tag needed) and, if you give a repository folder, adds it to
# a pacman repository there.
#   bash packaging/build-package.sh                    # the wernixshell package ends up in ./dist
#   bash packaging/build-package.sh /srv/repo          # ...and is added to /srv/repo/wernixshell.db.tar.zst
# Needs: base-devel (makepkg), git, cargo (builds exts, wernixd, wrx and pbd), nodejs (the tests run during the build),
# and on x86_64 blood-lang and wgpu-native from the AUR (they build the system monitor).
set -euo pipefail
here="$(cd "$(dirname "$0")/.." && pwd)"
if [[ $(uname -m) == x86_64 ]] && command -v pacman >/dev/null && ! pacman -T blood-lang wgpu-native >/dev/null; then
  # From the AUR, so makepkg cannot fetch them. yay shows what it is about to do and asks.
  if command -v yay >/dev/null; then yay -S --needed blood-lang wgpu-native || true; fi
  if ! pacman -T blood-lang wgpu-native >/dev/null; then
    echo "The system monitor needs two AUR packages first: yay -S --needed blood-lang wgpu-native" >&2
    exit 1
  fi
fi
ver="$(sed -n 's/^pkgver=//p' "$here/packaging/PKGBUILD")"
work="$(mktemp -d)"; trap 'rm -rf "$work"' EXIT
git -C "$here" archive --format=tar.gz --prefix="wernixshell-$ver/" -o "$work/wernixshell-$ver.tar.gz" HEAD
# Use the archive just made instead of downloading the release tag (whose checksum cannot match it).
sed -e 's|^source=.*|source=("$pkgname-$pkgver.tar.gz")|' -e "s|^sha256sums=.*|sha256sums=('SKIP')|" "$here/packaging/PKGBUILD" > "$work/PKGBUILD"
cp "$here/packaging/wernixshell.install" "$work/"
mkdir -p "$here/dist"
(cd "$work" && PKGDEST="$here/dist" makepkg -sf --noconfirm)
pkg="$(ls -t "$here"/dist/wernixshell-*.pkg.tar.zst | head -1)"
echo "Built: $pkg"
if [[ ${1:-} ]]; then
  mkdir -p "$1"; cp "$pkg" "$1/"
  repo-add "$1/wernixshell.db.tar.zst" "$1/$(basename "$pkg")"
  echo "Added to the repository in $1"
fi
