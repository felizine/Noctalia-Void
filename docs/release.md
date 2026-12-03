# Releasing

## Local build

```sh
make packages
make iso
```

Artifacts:

- `build/out/noctalia-void-YYYYMMDD.iso`
- `build/out/*.sha256`
- `build/repo/` — xbps packages and repository metadata

## GitHub release

```sh
PUBLISH=1 TAG=v0.1.0 ./scripts/release.sh
```

The self-hosted workflow does the same on a `v*` tag.

## GitHub file size limits

GitHub release assets are limited to 2 GiB per file. The ISO is currently
expected to fit below that limit. If it grows, split it:

```sh
split -b 1900M -d -a 3 noctalia-void.iso noctalia-void.iso.part-
sha256sum noctalia-void.iso > noctalia-void.iso.sha256
```

Upload the parts plus the checksum and a short `join.sh`:

```sh
cat noctalia-void.iso.part-* > noctalia-void.iso
sha256sum -c noctalia-void.iso.sha256
```

## xbps repository

The installed system expects the project repository at:

```text
https://raw.githubusercontent.com/felizine/Noctalia-Void/xbps-repo/x86_64-musl
```

Publish `build/repo/` to the `xbps-repo` branch. Until the repository is
signed, installed systems must import the key or use `--allow-unsigned` for
testing only.

Signing:

```sh
xbps-rindex -S --privkey build/keys/private.pem build/repo/*.xbps
xbps-rindex -s --privkey build/keys/private.pem build/repo
```

The public key belongs in the ISO at `/var/db/xbps/keys/`. The private key
must never be committed; keep it offline and provide it to CI as a secret.
