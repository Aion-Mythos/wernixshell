#!/usr/bin/env bash
# Builds the pacman package from this checkout (no GitHub tag needed) and, if you give a repository folder, adds it to
# a pacman repository there.
#   bash packaging/build-package.sh                    # package ends up in ./dist
#   bash packaging/build-package.sh /srv/wernix-repo   # ...and is added to /srv/wernix-repo/wernix.db.tar.zst
# Needs: base-devel (makepkg), git, cargo (builds exts), nodejs (the tests run during the build).
set -euo pipefail
here="$(cd "$(dirname "$0")/.." && pwd)"
ver="$(sed -n 's/^pkgver=//p' "$here/packaging/PKGBUILD")"
work="$(mktemp -d)"; trap 'rm -rf "$work"' EXIT
git -C "$here" archive --format=tar.gz --prefix="wernixshell-$ver/" -o "$work/wernixshell-$ver.tar.gz" HEAD
# Use the archive just made instead of downloading the release tag (whose checksum cannot match it).
sed -e 's|^source=.*|source=("$pkgname-$pkgver.tar.gz")|' -e "s|^sha256sums=.*|sha256sums=('SKIP')|" "$here/packaging/PKGBUILD" > "$work/PKGBUILD"
mkdir -p "$here/dist"
(cd "$work" && PKGDEST="$here/dist" makepkg -f --noconfirm)
pkg="$(ls -t "$here"/dist/wernixshell-*.pkg.tar.zst | head -1)"
echo "Built: $pkg"
if [[ ${1:-} ]]; then
  mkdir -p "$1"; cp "$pkg" "$1/"
  repo-add "$1/wernix.db.tar.zst" "$1/$(basename "$pkg")"
  echo "Added to the repository in $1"
fi
