#!/usr/bin/env bash
# Writes LIBDIR/licenses for the DLLs that `make build-flow-c-camera` copies
# next to libamvflow.dll on Windows (Aravis, GLib and the libraries they
# use), which the editor's package ships with it: each package's licence
# files, in a folder named after the package, and THIRD-PARTY-DLLS.txt,
# which gives for each DLL where it comes from, its version, its licence
# and where its source is. A DLL that is neither Aravis (built by
# tools/build_aravis_windows.sh) nor from an MSYS2 package is an error, so
# that none is shipped without its licence.
#
# Also writes LIBDIR/lgpl-sources.txt (not shipped): the source archive of
# each of those libraries under the LGPL, one URL a line, which CI fetches
# for the release to carry next to the package.
#
#     tools/third_party_notices.sh build/flow-c-camera-lib
#
# Run in the MSYS2 MINGW64 shell the DLLs were copied from.
set -euo pipefail

libdir=$1
prefix=${MINGW_PREFIX:-/mingw64}
package_prefix=${MINGW_PACKAGE_PREFIX:-mingw-w64-x86_64}-
out="$libdir/licenses"
list="$out/THIRD-PARTY-DLLS.txt"
sources="$libdir/lgpl-sources.txt"

rm -rf "$out"
mkdir -p "$out"
: > "$sources"
cat > "$list" <<'EOF'
The DLLs next to libamvflow.dll, the AMV Flow engine with the Camera node.
Each is a library of its own, linked dynamically, so it can be replaced by
a compatible build of the same library. For each: where it comes from, its
version, its licence (the licence files are in the folder named) and where
its source is. The source of each one under the LGPL is also attached to
the release of AMV this package comes from:
https://github.com/gomurin0428/AdaMachineVision/releases

EOF

for dll in "$libdir"/*.dll; do
  name=$(basename "$dll")
  if [ "$name" = libamvflow.dll ]; then
    continue
  elif [ "$name" = libaravis-0.8-0.dll ]; then
    version=$(pkg-config --modversion aravis-0.8)
    from="Aravis $version, built from its release"
    licence=LGPL-2.1-or-later
    folder=aravis
    source="https://github.com/AravisProject/aravis/releases/download/$version/aravis-$version.tar.xz"
  elif package=$(pacman -Qqo "$prefix/bin/$name" 2>/dev/null); then
    version=$(pacman -Q "$package" | cut -d ' ' -f 2)
    desc="/var/lib/pacman/local/$package-$version/desc"
    base=$(awk '/^%BASE%$/ {getline; print}' "$desc")
    if [ -z "$base" ]; then
      echo "$name: no base package in $desc" >&2
      exit 1
    fi
    # The licences of what the DLL is, not of the package's documentation.
    licence=$(awk '/^%LICENSE%$/ {f = 1; next} /^$/ {f = 0} f' "$desc" \
      | { grep -v '^documentation:' || true; } | sed 's/spdx://g' \
      | paste -s -d ';' - | sed 's/;/; /g')
    if [ "$name" = libintl-8.dll ]; then
      # gettext-runtime's programs are GPL; its libintl is LGPL.
      licence=LGPL-2.1-or-later
    fi
    if [ -z "$licence" ]; then
      echo "$name: no licence in $desc" >&2
      exit 1
    fi
    # A GPL or AGPL term, other than the GPL with the GCC Runtime Library
    # Exception (GCC's own runtime DLLs, which may be shipped).
    gpl=$(printf '%s\n' "$licence" | tr ';' '\n' \
      | { grep -v 'WITH GCC-exception' || true; } \
      | { grep -E '(^|[ (])A?GPL' || true; })
    if [ -n "$gpl" ]; then
      echo "$name: under the GPL ($licence), which AMV cannot ship" >&2
      exit 1
    fi
    from="MSYS2 package $package $version"
    folder=${package#"$package_prefix"}
    # MSYS2 names source archives with ~ for the epoch's colon.
    source="https://repo.msys2.org/mingw/sources/$base-${version/:/\~}.src.tar.zst"
  else
    echo "$name: neither Aravis nor from an MSYS2 package" >&2
    exit 1
  fi
  if [ ! -d "$out/$folder" ]; then
    if [ ! -d "$prefix/share/licenses/$folder" ]; then
      echo "$name: no licence in $prefix/share/licenses/$folder" >&2
      if [ "$folder" = aravis ]; then
        echo "install Aravis's COPYING there (optional/aravis/README.md)" >&2
      fi
      exit 1
    fi
    cp -r "$prefix/share/licenses/$folder" "$out/$folder"
  fi
  printf '%s\n  %s\n  Licence: %s (folder %s)\n  Source: %s\n' \
    "$name" "$from" "$licence" "$folder" "$source" >> "$list"
  case $licence in
    *LGPL*)
      grep -q -x -F "$source" "$sources" || echo "$source" >> "$sources" ;;
  esac
done
