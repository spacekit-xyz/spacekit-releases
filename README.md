# SpaceKit releases

Signed downloads of SpaceKit tools. Source for these tools is not in this
repository.

| Tool | What it is | License |
| --- | --- | --- |
| `gf-system1` | System 1 decision brain: CLI and MCP server for building, training and serving small decision brains on CPU | Apache-2.0 (LICENSE inside each archive) |
| `spacekit` | SpaceKit command line interface | SpaceKit EULA (coming with the first CLI release) |

## Install

macOS and Linux:

```sh
curl -fsSL https://raw.githubusercontent.com/spacekit-xyz/spacekit-releases/main/install.sh | sh -s -- gf-system1
```

A specific version: `VERSION=0.1.0 sh install.sh gf-system1`. Another folder:
`INSTALL_DIR=/usr/local/bin`.

Windows: download `gf-system1-<version>-x86_64-pc-windows-msvc.zip` from
[Releases](https://github.com/spacekit-xyz/spacekit-releases/releases).

### Use gf-system1 from an MCP client

```sh
claude mcp add growformer -- gf-system1 mcp --dir ~/brains
```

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
`gf-system1-v0.1.0`, `spacekit-v0.1.0`.
