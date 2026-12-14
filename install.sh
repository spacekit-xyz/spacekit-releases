#!/bin/sh
# SpaceKit installer.
#
#   curl -fsSL https://raw.githubusercontent.com/spacekit-xyz/spacekit-releases/main/install.sh | sh -s -- gf-system1
#   curl -fsSL .../install.sh | sh -s -- spacekit
#
# Options (environment variables):
#   VERSION=0.1.0          install that version instead of the newest release
#   INSTALL_DIR=~/bin      where to put the binary (default: ~/.local/bin)
#   NODE_DIR=~/.spacekit/bin
#                          spacekit only: where to put the node programs that ship
#                          with it (storage, messaging HTTP, compute). The CLI and
#                          SpaceKit OS look there, so Local mode works without
#                          shell setup.
#   SPACEKIT_RELEASES_BASE=https://releases.spacekit.xyz
#                          download from a mirror instead of GitHub (with VERSION)
#
# Each release carries SHA384SUMS, signed offline with two SpaceKit release
# keys: HSS/LMS (SHA-256/192, NIST SP 800-208) in SHA384SUMS.lms.sig and
# ML-DSA-87 in SHA384SUMS.mldsa.json. The installer always checks the
# download's SHA-384 against SHA384SUMS. A shell script can't verify LMS or
# ML-DSA-87 itself, so:
#   - when a `spacekit` CLI is already installed, the installer has it verify
#     both signatures (`spacekit release verify-sums`, pinned keys below) and
#     refuses to install if either check fails;
#   - on a first install there is nothing to verify with yet: the download is
#     trusted through HTTPS and SHA384SUMS, and the installer says so. Every
#     later install or upgrade is signature-checked.
set -eu

REPO="spacekit-xyz/spacekit-releases"
# Release keys (pins). Set after the key ceremony; while either is empty the
# signature check is skipped with a warning.
#   SHA-384 of the LMS public key (release-lms.pub), 96 hex
RELEASE_LMS_KEY_SHA384="${SPACEKIT_RELEASE_LMS_KEY_SHA384:-f8375f7eba2af1d1b2b930ad0ae2efb77eba4fe11d8ce5f46276e59240b91ca239e81d4449f833a3b8af17ee14df4561}"
#   DID of the ML-DSA-87 release publisher key
RELEASE_MLDSA_DID="${SPACEKIT_RELEASE_MLDSA_DID:-did:spacekit:681ba0ab692b554676209d417bf37f484a45b2ff}"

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
curl -fsSL -o "$tmp/SHA384SUMS" "$base/SHA384SUMS" || die "SHA384SUMS missing from $tag"

# Release signatures, checked by an already-installed spacekit CLI.
verifier="$(command -v spacekit 2>/dev/null || true)"
if [ -n "$RELEASE_LMS_KEY_SHA384" ] && [ -n "$RELEASE_MLDSA_DID" ] && [ -n "$verifier" ] \
   && "$verifier" release verify-sums --help >/dev/null 2>&1; then
  for f in SHA384SUMS.lms.sig SHA384SUMS.mldsa.json release-lms.pub; do
    curl -fsSL -o "$tmp/$f" "$base/$f" || die "$f missing from $tag"
  done
  "$verifier" release verify-sums "$tmp/SHA384SUMS" \
    --lms-public-key "$tmp/release-lms.pub" --lms-pin "$RELEASE_LMS_KEY_SHA384" \
    --lms-sig "$tmp/SHA384SUMS.lms.sig" \
    --mldsa-sig "$tmp/SHA384SUMS.mldsa.json" --mldsa-did "$RELEASE_MLDSA_DID" \
    --signatures-only >/dev/null || die "release signatures for $tag did not verify"
  say "Release signatures OK (LMS + ML-DSA-87)"
else
  say "note: release signatures not checked (no spacekit CLI with release verify-sums, or no pinned keys);"
  say "      the download is checked against SHA384SUMS over HTTPS only. After installing, run:"
  say "      spacekit release verify-sums SHA384SUMS --lms-public-key release-lms.pub (see the release notes)"
fi

expected="$(grep " $asset\$" "$tmp/SHA384SUMS" | cut -d' ' -f1)"
[ -n "$expected" ] || die "$asset is not listed in SHA384SUMS"
if command -v sha384sum >/dev/null 2>&1; then
  actual="$(sha384sum "$tmp/$asset" | cut -d' ' -f1)"
else
  actual="$(shasum -a 384 "$tmp/$asset" | cut -d' ' -f1)"
fi
[ "$expected" = "$actual" ] || die "checksum mismatch for $asset"

tar -xzf "$tmp/$asset" -C "$tmp"
dir="${INSTALL_DIR:-$HOME/.local/bin}"
mkdir -p "$dir"
install -m 0755 "$tmp/$TOOL-$VERSION-$target/$TOOL" "$dir/$TOOL"
say "Installed $TOOL $VERSION to $dir/$TOOL"

# The spacekit archive may also carry the node programs `spacekit network up`
# starts. They go to ~/.spacekit/bin, the first place the CLI looks after its
# SPACEKIT_*_BIN variables (desktop apps don't read shell profiles).
if [ "$TOOL" = "spacekit" ]; then
  node_dir="${NODE_DIR:-$HOME/.spacekit/bin}"
  for node in spacekit-storage-node spacekit-messaging-http spacekit-compute-node; do
    src="$tmp/$TOOL-$VERSION-$target/$node"
    [ -f "$src" ] || continue
    mkdir -p "$node_dir"
    install -m 0755 "$src" "$node_dir/$node"
    say "Installed $node to $node_dir/$node"
  done
fi

case ":$PATH:" in
  *":$dir:"*) ;;
  *) say "Add $dir to your PATH, for example: export PATH=\"$dir:\$PATH\"" ;;
esac

if [ "$TOOL" = "gf-system1" ]; then
  say ""
  say "Use it from Claude Code (or any MCP client):"
  say "  claude mcp add growformer -- $dir/gf-system1 mcp --dir ~/brains"
fi
