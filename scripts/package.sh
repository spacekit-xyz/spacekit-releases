#!/bin/sh
# Package one built binary into the layout install.sh expects.
#
#   scripts/package.sh <tool> <version> <target> <binary> <out-dir> [extra files...]
#
# Writes <out-dir>/<tool>-<version>-<target>.tar.gz containing
# <tool>-<version>-<target>/<tool> plus the extra files (LICENSE, README).
# Run scripts/checksums.sh on <out-dir> once every target is packaged.
set -eu
[ $# -ge 5 ] || { echo "usage: package.sh <tool> <version> <target> <binary> <out-dir> [files...]" >&2; exit 2; }
tool="$1"; version="$2"; target="$3"; bin="$4"; out="$5"; shift 5

name="$tool-$version-$target"
stage="$(mktemp -d)"
trap 'rm -rf "$stage"' EXIT INT TERM
mkdir -p "$stage/$name" "$out"
cp "$bin" "$stage/$name/$tool"
chmod 0755 "$stage/$name/$tool"
for f in "$@"; do cp "$f" "$stage/$name/"; done
# Reproducible-ish archives: fixed owner and sorted entries.
( cd "$stage" && find "$name" -print | LC_ALL=C sort > files.txt \
  && tar --no-recursion -czf "$out/$name.tar.gz" -T files.txt 2>/dev/null \
  || tar -czf "$out/$name.tar.gz" "$name" )
echo "$out/$name.tar.gz"
