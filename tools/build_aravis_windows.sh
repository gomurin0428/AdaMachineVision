#!/usr/bin/env bash
# Builds the pinned Aravis release from source into MSYS2 MINGW64
# ($MINGW_PREFIX), as the Windows CI jobs need it (optional/aravis/README.md,
# "Windows (MSYS2 MINGW64)"): only the GigE and core parts. Its licence goes
# to $MINGW_PREFIX/share/licenses/aravis, where MSYS2's packages keep theirs,
# so that tools/third_party_notices.sh finds it.
#
# Run in an MSYS2 MINGW64 shell with Alire's GNAT toolchain selected (ALR,
# default ~/.local/bin/alr.exe): GNAT and MSYS2's GCC must target the same
# ABI, which is checked first.
set -euo pipefail

version=0.8.33
tag_commit=99081fbda9e820a171d2aaccea0bc95ba5f8c37b
tarball_sha256=3c4409a12ea70bba4de25e5b08c777112de854bc801896594f2cb6f8c2bd6fbc
alr=${ALR:-$HOME/.local/bin/alr.exe}

mingw_target=$(gcc -dumpmachine)
gnat_target=$("$alr" -n exec -- gcc -dumpmachine | tail -n 1 | tr -d '\r')
printf 'MSYS2 GCC target: %s\nGNAT GCC target: %s\n' \
  "$mingw_target" "$gnat_target"
test "$mingw_target" = "$gnat_target"

printf 'Aravis %s, release commit %s\n' "$version" "$tag_commit"
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
archive="$tmp/aravis-$version.tar.xz"
curl -fsSL --retry 3 --connect-timeout 30 --speed-limit 1000 --speed-time 30 \
  -o "$archive" \
  "https://github.com/AravisProject/aravis/releases/download/$version/aravis-$version.tar.xz"
printf '%s  %s\n' "$tarball_sha256" "$archive" | sha256sum -c -
# The checked archive is kept in build/deps: it is the source that the
# editor's package ships Aravis with (the CI job attaches it to the release).
deps="$(dirname "$0")/../build/deps"
mkdir -p "$deps"
cp "$archive" "$deps/"
tar -xf "$archive" -C "$tmp"
source_dir="$tmp/aravis-$version"
mingw_prefix=$(cygpath -m "$MINGW_PREFIX")
CC=gcc CXX=g++ meson setup \
  "$tmp/build" "$source_dir" \
  --prefix="$mingw_prefix" --libdir=lib --buildtype=plain \
  -Ddocumentation=disabled -Dgst-plugin=disabled \
  -Dintrospection=disabled -Dusb=disabled \
  -Dpacket-socket=disabled -Dviewer=disabled -Dtests=false
ninja -C "$tmp/build" install
test "$(pkg-config --modversion aravis-0.8)" = "$version"
install -D -m 644 "$source_dir/COPYING" \
  "$MINGW_PREFIX/share/licenses/aravis/COPYING"
