#!/bin/sh
# Write SHA384SUMS for every archive in a release folder, in the
# "<hash>  <file>" format that install.sh, `sha384sum -c` and
# `spacekit release verify-sums` read. SHA384SUMS is what the release keys
# sign (offline, LMS + ML-DSA-87). SHA256SUMS is written too, only because
# Homebrew formulas need SHA-256; nothing trusts it.
#
#   scripts/checksums.sh <dir>
set -eu
dir="${1:?usage: checksums.sh <dir>}"
cd "$dir"
files="$(ls *.tar.gz *.zip 2>/dev/null | LC_ALL=C sort)"
if command -v sha384sum >/dev/null 2>&1; then s384="sha384sum"; else s384="shasum -a 384"; fi
if command -v sha256sum >/dev/null 2>&1; then s256="sha256sum"; else s256="shasum -a 256"; fi
echo "$files" | xargs $s384 > SHA384SUMS
echo "$files" | xargs $s256 > SHA256SUMS
cat SHA384SUMS
