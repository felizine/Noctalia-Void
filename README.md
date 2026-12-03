# Noctalia Void

An **unofficial** Void Linux `x86_64-musl` + **runit** desktop image built around the
[Noctalia](https://noctalia.dev) stack:

- **Umbriel** Wayland compositor
- **Noctalia Shell**
- **Luciole** file manager
- **Noctalia Greeter** on greetd

The live image boots into the Noctalia desktop and starts the **Calamares**
installer. Installed systems boot with **Limine**, keeping older kernels in the
boot menu so a bad kernel upgrade can be bypassed.

> This project is not affiliated with or endorsed by the Void Linux project,
> the Noctalia project, or any upstream distribution.

## Status

Early development. The current milestones are:

1. Build the Noctalia packages for Void musl.
2. Boot a live Noctalia desktop in a VM.
3. Complete a Calamares install with Limine.
4. Publish a signed xbps repository and release ISO.

Verified so far:

- A stock Void `x86_64-musl` ISO built with the same container/loop pipeline
  boots under both UEFI and BIOS in QEMU.
- Noctalia Greeter 1.7.2 and Umbriel build successfully on Void musl.

See [`docs/architecture.md`](docs/architecture.md) and
[`docs/testing.md`](docs/testing.md).

## Build

Requirements on the build host:

- Docker, with permission to run privileged containers
- `git`, `make`, `sha256sum`, `qemu-system-x86_64` for VM tests
- About 25 GB of free disk space

```sh
make packages     # build Noctalia/Umbriel/Luciole/Greeter/Calamares for musl
make iso          # build the hybrid live ISO
make test-boot    # boot the ISO in QEMU
```

Artifacts land in `build/out/` and packages in `build/repo/`.

The build runs in containers. The host is never modified.

## Self-hosted GitHub runner

The ISO is built on the owner's machine, not on GitHub-hosted runners.

```sh
RUNNER_TOKEN=<registration-token> make runner
```

Or use the manual instructions in [`docs/runner.md`](docs/runner.md).
The workflow only runs on `workflow_dispatch` and version tags; it is not
triggered by pull requests from forks.

## Repository layout

```text
packages/       xbps-src templates for the Noctalia stack and Calamares
live/           files injected into the live rootfs
calamares/      Calamares settings, modules and branding
scripts/        package, ISO, VM and release scripts
tests/          VM boot/install test helpers
docs/           architecture, testing and release notes
```

## License

Project scripts and configuration are MIT licensed. Packaged upstream
software keeps its own license; see `LICENSES.md` after the first release.
