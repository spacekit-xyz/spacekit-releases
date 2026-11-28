#!/bin/sh
# Write SHA256SUMS for every archive in a release folder, in the
# "<hash>  <file>" format that install.sh and `sha256sum -c` read.
#
#   scripts/checksums.sh <dir>
set -eu
dir="${1:?usage: checksums.sh <dir>}"
cd "$dir"
if command -v sha256sum >/dev/null 2>&1; then sum="sha256sum"; else sum="shasum -a 256"; fi
ls *.tar.gz *.zip 2>/dev/null | LC_ALL=C sort | xargs $sum > SHA256SUMS
cat SHA256SUMS
