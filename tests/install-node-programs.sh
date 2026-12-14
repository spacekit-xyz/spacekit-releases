#!/bin/sh
# install.sh puts the node programs from a spacekit archive into NODE_DIR.
#   sh tests/install-node-programs.sh
set -eu
here="$(cd "$(dirname "$0")/.." && pwd)"
work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT INT TERM

case "$(uname -s)-$(uname -m)" in
  Darwin-arm64) target=aarch64-apple-darwin ;;
  Darwin-x86_64) target=x86_64-apple-darwin ;;
  Linux-x86_64) target=x86_64-unknown-linux-gnu ;;
  Linux-aarch64) target=aarch64-unknown-linux-gnu ;;
esac
v=9.9.9
mkdir -p "$work/build" "$work/mirror/spacekit-v$v"
for f in spacekit spacekit-storage-node spacekit-messaging-http; do
  printf '#!/bin/sh\necho %s\n' "$f" > "$work/build/$f"
done
( cd "$work/build" && sh "$here/scripts/package.sh" spacekit "$v" "$target" spacekit "$work/mirror/spacekit-v$v" \
    spacekit-storage-node spacekit-messaging-http >/dev/null )
( cd "$work/mirror/spacekit-v$v" && sh "$here/scripts/checksums.sh" . >/dev/null )

# A PATH without spacekit: the first-install case, where signatures can't be
# checked yet and only SHA384SUMS is (see install.sh).
PATH=/usr/bin:/bin SPACEKIT_RELEASES_BASE="file://$work/mirror" VERSION=$v INSTALL_DIR="$work/bin" NODE_DIR="$work/nodes" \
  sh "$here/install.sh" spacekit 2>"$work/log" || { echo "FAIL: install.sh exited $?"; cat "$work/log"; exit 1; }

fail() { echo "FAIL: $*"; cat "$work/log"; exit 1; }
[ -x "$work/bin/spacekit" ] || fail "spacekit not installed"
[ -x "$work/nodes/spacekit-storage-node" ] || fail "storage node not installed"
[ -x "$work/nodes/spacekit-messaging-http" ] || fail "messaging not installed"
[ ! -e "$work/nodes/spacekit-compute-node" ] || fail "compute node appeared from nowhere"
[ ! -e "$work/bin/spacekit-storage-node" ] || fail "node program landed in INSTALL_DIR"
grep -q "Installed spacekit-storage-node to $work/nodes/spacekit-storage-node" "$work/log" || fail "no install message"
echo "install-node-programs: ok"
