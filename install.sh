#!/bin/sh
# SpaceKit installer.
#
#   curl -fsSL https://raw.githubusercontent.com/spacekit-xyz/spacekit-releases/main/install.sh | sh -s -- gf-system1
#   curl -fsSL .../install.sh | sh -s -- spacekit
#
# Options (environment variables):
#   VERSION=0.1.0          install that version instead of the newest release
#   INSTALL_DIR=~/bin      where to put the binary (default: ~/.local/bin)
#   SPACEKIT_RELEASES_BASE=https://releases.spacekit.xyz
#                          download from a mirror instead of GitHub (with VERSION)
#
# The installer checks the download against SHA256SUMS from the same release.
# If minisign is installed it also checks SHA256SUMS.minisig against the
# SpaceKit release key below, and refuses to install when that check fails.
set -eu

REPO="spacekit-xyz/spacekit-releases"
# minisign public key for SpaceKit releases. Placeholder until the release
# key is generated; the signature check is skipped while it is empty.
MINISIGN_PUBKEY=""

TOOL="${1:-}"
case "$TOOL" in
  gf-system1|spacekit) ;;
  *) echo "usage: install.sh <gf-system1|spacekit>" >&2; exit 2 ;;
esac

say() { printf '%s\n' "$*" >&2; }
die() { say "error: $*"; exit 1; }
need() { command -v "$1" >/dev/null 2>&1 || die "$1 is required"; }

need curl
need tar
need uname

os="$(uname -s)"
arch="$(uname -m)"
case "$os" in
  Darwin) os="apple-darwin" ;;
  Linux) os="unknown-linux-gnu" ;;
  *) die "unsupported OS $os (Windows: download the .zip from https://github.com/$REPO/releases)" ;;
esac
case "$arch" in
  x86_64|amd64) arch="x86_64" ;;
  arm64|aarch64) arch="aarch64" ;;
  *) die "unsupported CPU $arch" ;;
esac
target="$arch-$os"

if [ -z "${VERSION:-}" ]; then
  # One repo holds several tools, so GitHub's single "latest" release is not
  # enough: take the newest non-prerelease whose tag starts with "<tool>-v".
  VERSION="$(curl -fsSL "https://api.github.com/repos/$REPO/releases?per_page=100" \
    | grep -o "\"tag_name\": *\"$TOOL-v[^\"]*\"" \
    | head -n 1 | sed "s/.*\"$TOOL-v\([^\"]*\)\"/\1/")" || true
  [ -n "$VERSION" ] || die "no $TOOL release found in $REPO"
fi
VERSION="${VERSION#v}"

tag="$TOOL-v$VERSION"
asset="$TOOL-$VERSION-$target.tar.gz"
# SPACEKIT_RELEASES_BASE points at a mirror (or a local folder, file://...)
# holding <tag>/<asset>; it needs VERSION set, since mirrors have no API.
if [ -n "${SPACEKIT_RELEASES_BASE:-}" ]; then
  base="${SPACEKIT_RELEASES_BASE%/}/$tag"
else
  base="https://github.com/$REPO/releases/download/$tag"
fi

tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT INT TERM

say "Downloading $asset"
curl -fsSL -o "$tmp/$asset" "$base/$asset" || die "no build of $TOOL $VERSION for $target"
curl -fsSL -o "$tmp/SHA256SUMS" "$base/SHA256SUMS" || die "SHA256SUMS missing from $tag"

if [ -n "$MINISIGN_PUBKEY" ] && command -v minisign >/dev/null 2>&1; then
  curl -fsSL -o "$tmp/SHA256SUMS.minisig" "$base/SHA256SUMS.minisig" || die "SHA256SUMS.minisig missing from $tag"
  minisign -Vm "$tmp/SHA256SUMS" -P "$MINISIGN_PUBKEY" >/dev/null || die "signature check failed for SHA256SUMS"
  say "Signature OK"
fi

expected="$(grep " $asset\$" "$tmp/SHA256SUMS" | cut -d' ' -f1)"
[ -n "$expected" ] || die "$asset is not listed in SHA256SUMS"
if command -v sha256sum >/dev/null 2>&1; then
  actual="$(sha256sum "$tmp/$asset" | cut -d' ' -f1)"
else
  actual="$(shasum -a 256 "$tmp/$asset" | cut -d' ' -f1)"
fi
[ "$expected" = "$actual" ] || die "checksum mismatch for $asset"

tar -xzf "$tmp/$asset" -C "$tmp"
dir="${INSTALL_DIR:-$HOME/.local/bin}"
mkdir -p "$dir"
install -m 0755 "$tmp/$TOOL-$VERSION-$target/$TOOL" "$dir/$TOOL"
say "Installed $TOOL $VERSION to $dir/$TOOL"

case ":$PATH:" in
  *":$dir:"*) ;;
  *) say "Add $dir to your PATH, for example: export PATH=\"$dir:\$PATH\"" ;;
esac

if [ "$TOOL" = "gf-system1" ]; then
  say ""
  say "Use it from Claude Code (or any MCP client):"
  say "  claude mcp add growformer -- $dir/gf-system1 mcp --dir ~/brains"
fi
