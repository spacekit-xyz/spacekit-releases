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

Each release has `SHA256SUMS`, a minisign signature `SHA256SUMS.minisig`, and
a Sigstore bundle (`*.sigstore.json`) per file.

```sh
sha256sum -c SHA256SUMS --ignore-missing
minisign -Vm SHA256SUMS -P <SpaceKit release key>
cosign verify-blob --bundle gf-system1-0.1.0-aarch64-apple-darwin.tar.gz.sigstore.json \
  --certificate-oidc-issuer https://token.actions.githubusercontent.com \
  --certificate-identity-regexp '^https://github.com/spacekit-xyz/' \
  gf-system1-0.1.0-aarch64-apple-darwin.tar.gz
```

## Release tags

One repo holds several tools, so tags carry the tool name:
`gf-system1-v0.1.0`, `spacekit-v0.1.0`.
