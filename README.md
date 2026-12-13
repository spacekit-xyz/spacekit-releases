# SpaceKit releases

Signed downloads of SpaceKit tools. Source for these tools is not in this
repository.

| Tool | What it is | License |
| --- | --- | --- |
| `gf-system1` | System 1 decision brain: CLI and MCP server for building, training and serving small decision brains on CPU | Apache-2.0 (LICENSE inside each archive) |
| `spacekit` | SpaceKit command line interface | SpaceKit EULA (coming with the first CLI release) |
| SpaceKit Desktop | The SpaceKit app for macOS, Windows and Linux | SpaceKit EULA |

## Install

macOS and Linux:

```sh
curl -fsSL https://raw.githubusercontent.com/spacekit-xyz/spacekit-releases/main/install.sh | sh -s -- gf-system1
```

A specific version: `VERSION=0.1.0 sh install.sh gf-system1`. Another folder:
`INSTALL_DIR=/usr/local/bin`.

The `spacekit` archive also carries the node programs that `spacekit network up`
starts (`spacekit-storage-node`, `spacekit-messaging-http`,
`spacekit-compute-node`); the installer puts them in `~/.spacekit/bin`
(`NODE_DIR` to change it), where the CLI and SpaceKit OS look for them. Package
them as extra files: `scripts/package.sh spacekit <version> <target> spacekit
<out> spacekit-storage-node spacekit-messaging-http spacekit-compute-node LICENSE`.

Windows: download `gf-system1-<version>-x86_64-pc-windows-msvc.zip` from
[Releases](https://github.com/spacekit-xyz/spacekit-releases/releases).

### Use gf-system1 from an MCP client

```sh
claude mcp add growformer -- gf-system1 mcp --dir ~/brains
```

## SpaceKit Desktop

Installers are attached to releases tagged `desktop-v<version>`, with the same
file names every time:

| Platform | File |
| --- | --- |
| macOS (Apple silicon and Intel) | `SpaceKit-Desktop-macos-universal.dmg` |
| Windows 10/11 (x64) | `SpaceKit-Desktop-windows-x64-setup.exe` |
| Linux (x86_64) | `SpaceKit-Desktop-linux-x86_64.AppImage`, `SpaceKit-Desktop-linux-amd64.deb` |

Download links have the form

```
https://github.com/spacekit-xyz/spacekit-releases/releases/download/desktop-v<version>/<file>
```

`/releases/latest/download/…` is not used: this repo holds several tools, so
"latest" can be another tool's release. Sites link to a version instead:
spacekit.xyz sets `VITE_DESKTOP_DOWNLOAD_URL` to
`https://github.com/spacekit-xyz/spacekit-releases/releases/download/desktop-v<version>`
and appends the file name, and that setting moves to each new version when it
is published. Each release also carries `desktop-latest.json` (version, base
URL, file names and SHA-384) for tools that want to look the newest one up.

The installers are built by SpaceKit Desktop's own CI
(`ci/spacekit-os/release-desktop.yml`, which goes in spacekit-os). A tag build
refuses to publish unsigned installers (Apple Developer ID and notarization,
Windows code signing); the release is a draft until its `SHA384SUMS` is
signed offline, like every release here.

## Verify a download

Each release has `SHA384SUMS`, signed offline with two SpaceKit release keys:
HSS/LMS with SHA-256/192 (NIST SP 800-208) in `SHA384SUMS.lms.sig` and
ML-DSA-87 in `SHA384SUMS.mldsa.json`, plus the LMS public key `release-lms.pub`.
A Sigstore bundle (`*.sigstore.json`) per file records which CI run built it;
it is provenance, not the trust anchor.

```sh
sha384sum -c SHA384SUMS --ignore-missing          # macOS: shasum -a 384 -c
SPACEKIT_RELEASE_LMS_KEY_SHA384=<pin> SPACEKIT_RELEASE_MLDSA_DID=<did> \
  spacekit release verify-sums SHA384SUMS --lms-public-key release-lms.pub
```

`install.sh` always checks SHA-384. When a `spacekit` CLI is already installed
it also has it verify both signatures before installing anything; a first
install relies on HTTPS and SHA384SUMS and says so. `SHA256SUMS` is published
only for the Homebrew formula.

## Publishing a release

CI builds the archives and opens a **draft** release with `SHA384SUMS`. The
signatures are made offline by the holder of the release keys (spacekit-core
`docs/RELEASE_SIGNING.md`):

```sh
spacekit release lms sign SHA384SUMS --private-state release-lms.state --out SHA384SUMS.lms.sig
spacekit release mldsa sign SHA384SUMS --key release-publisher.json --out SHA384SUMS.mldsa.json
```

Upload `SHA384SUMS.lms.sig`, `SHA384SUMS.mldsa.json` and `release-lms.pub` to
the draft, then publish it.

## Release tags

One repo holds several tools, so tags carry the tool name:
`gf-system1-v0.1.0`, `spacekit-v0.1.0`, `desktop-v0.1.3`.
