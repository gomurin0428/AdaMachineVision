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
#     tools/third_party_notices.sh build/flow-c-camera-lib
#
# Run in the MSYS2 MINGW64 shell the DLLs were copied from.
set -euo pipefail

libdir=$1
prefix=${MINGW_PREFIX:-/mingw64}
package_prefix=${MINGW_PACKAGE_PREFIX:-mingw-w64-x86_64}-
out="$libdir/licenses"
list="$out/THIRD-PARTY-DLLS.txt"

rm -rf "$out"
mkdir -p "$out"
cat > "$list" <<'EOF'
The DLLs next to libamvflow.dll, the AMV Flow engine with the Camera node.
Each is a library of its own, linked dynamically, so it can be replaced by
a compatible build of the same library. For each: where it comes from, its
version, its licence (the licence files are in the folder named) and where
its source is.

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
    test -n "$base"
    licence=$(awk '/^%LICENSE%$/ {f = 1; next} /^$/ {f = 0} f' "$desc" \
      | sed 's/spdx://g' | paste -s -d ';' - | sed 's/;/; /g')
    from="MSYS2 package $package $version"
    folder=${package#"$package_prefix"}
    source="https://repo.msys2.org/mingw/sources/$base-$version.src.tar.zst"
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
done
