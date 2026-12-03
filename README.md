# Noctalia Void

<div align="center">

**A Wayland desktop operating system built on Void Linux (musl + runit)**

Umbriel · Noctalia Shell · Luciole · Noctalia Greeter

</div>

---

## What is this?

Noctalia Void is a complete, bootable desktop OS image that combines the
[Noctalia](https://noctalia.dev) desktop stack with the minimalism and
security of [Void Linux](https://voidlinux.org) using the **musl** libc and
the **runit** init system.

| Component | Role |
|---|---|
| [Umbriel](https://github.com/noctalia-dev/umbriel) | Wayland compositor |
| [Noctalia Shell](https://github.com/noctalia-dev/noctalia) | Desktop shell (bar, launcher, control center, lock screen) |
| [Luciole](https://github.com/noctalia-dev/luciole) | File manager |
| [Noctalia Greeter](https://github.com/noctalia-dev/noctalia-greeter) | Login screen (greetd) |
| Calamares | Graphical installer |
| Limine | Boot loader with kernel versioning and snapshot boot |
| btrfs + snapper | Filesystem with automatic snapshots and rollback |

> **Disclaimer:** This is an unofficial community build. It is not affiliated
> with or endorsed by the Void Linux project, the Noctalia project, or any
> upstream software vendor.

## Features

- **Live boot** — boot the ISO into the full Noctalia desktop, install from there
- **Graphical installer** — Calamares with a custom Noctalia Void theme
- **btrfs root with subvolumes** — `@`, `@home`, `@log`, `@cache` with `compress=zstd`
- **Snapshot rollback** — every kernel upgrade creates a snapshot; boot any
  snapshot directly from the Limine boot menu (including its matching kernel)
- **Kernel versioning** — older kernels stay in the boot menu; a bad kernel
  update can never lock you out
- **FAT32 `/boot`** — Limine only reads FAT, so kernels and initramfs live on
  a dedicated boot partition; the rest of the disk is btrfs
- **No systemd** — runit services, musl libc, minimal base
- **UEFI + BIOS** — hybrid GPT layout (UEFI) or msdos (BIOS), both boot via Limine

## Download

Pre-built ISO images are published on the [releases page](../../releases).

```text
noctalia-void-YYYYMMDD.iso    (~1.8 GB)
noctalia-void-YYYYMMDD.iso.sha256
```

## Install

### 1. Write the ISO

```sh
sudo dd if=noctalia-void-YYYYMMDD.iso of=/dev/sdX bs=4M status=progress oflag=sync
```

Or use [balenaEtcher](https://etcher.balena.io/) or any USB writer.

### 2. Boot

Select the USB drive in your firmware boot menu. The system boots directly
into the Noctalia desktop (live user: `live`, password: `voidlinux`).

### 3. Install

The installer opens automatically. If it doesn't, run:

```sh
calamares
```

Choose **Erase disk**, fill in your username and password, and install.
The installed system boots to the Noctalia Greeter login screen.

## Using the system

### Login

The installed system boots into the **Noctalia Greeter**. Select your user,
type your password, and the Umbriel + Noctalia desktop starts.

### Package management

```sh
sudo xbps-install -S <package>
sudo xbps-install -Su          # upgrade
```

### Safe upgrades with snapshots

Instead of running `xbps-install -Su` directly, use:

```sh
sudo noctalia-upgrade
```

This creates a **pre-upgrade btrfs snapshot** (and captures the current
kernel for boot), runs the upgrade, then creates a post-upgrade snapshot.

If the upgrade breaks something:

1. Reboot
2. In the Limine boot menu, open the **Snapshots** submenu
3. Select the pre-upgrade snapshot — it boots read-write through a tmpfs
   overlay so you can verify it works
4. Restore with `sudo snapper rollback` or `snapper undochange`

### Manual snapshots

```sh
sudo noctalia-snapshot "before I break something"
```

### Boot menu

Limine shows every installed kernel and the last 8 snapshots:

```text
Noctalia Void — 6.18.66_1
Snapshots
  Snapshot 5 — pre-upgrade 2026-12-03 14:00
  Snapshot 4 — manual
  ...
```

## Development

### Build from source

Requirements:

- Docker (with permission for privileged containers)
- ~25 GB free disk space
- `git`, `make`, `qemu-system-x86_64` (for testing)

```sh
git clone git@github.com:felizine/Noctalia-Void.git
cd Noctalia-Void

make packages     # build the Noctalia stack as xbps packages
make iso          # build the bootable live ISO
make test-boot    # boot the ISO in a VM
```

Artifacts land in `build/out/`.

### Project layout

```text
packages/       xbps-src templates (Noctalia, Umbriel, Luciole, Greeter, Portal, Calamares)
live/           files injected into the live and installed rootfs
calamares/      installer settings, custom Limine module, branding
scripts/        build, VM, and release automation
tests/          VM boot/install test helpers
docs/           architecture notes and runbooks
```

### Self-hosted CI

The ISO is built on the maintainer's machine (not GitHub-hosted runners).
The workflow runs only on `workflow_dispatch` and version tags.

```sh
gh auth login -h github.com    # one-time setup
make runner                    # install the self-hosted GitHub Actions runner
```

See [`docs/runner.md`](docs/runner.md) for details.

### Building the Noctalia packages individually

```sh
PACKAGES_TO_BUILD="noctalia-shell" make packages
PACKAGES_TO_BUILD="umbriel luciole" make packages
```

### Testing in a VM

```sh
make test-boot                         # UEFI live boot
FIRMWARE=bios make test-boot           # BIOS live boot
BOOT=disk make test-boot               # boot the installed disk
```

For the full test checklist, see [`tests/README.md`](tests/README.md).

## License

Project scripts, configuration, and branding are **MIT** licensed. See
[`LICENSE`](LICENSE).

The ISO contains software from many upstream projects under their own
licenses. See [`LICENSES.md`](LICENSES.md) for the main components.

## Acknowledgments

- [Void Linux](https://voidlinux.org) — the base distribution
- [Noctalia](https://noctalia.dev) — the desktop stack (Umbriel, Shell, Luciole, Greeter)
- [Calamares](https://calamares.io) — the installer framework
- [Limine](https://github.com/limine-bootloader/limine) — the boot loader
- [CachyOS](https://cachyos.org) — inspiration for the btrfs + Limine + snapshot boot design
- [limine-entry-tool](https://gitlab.com/Zesko/limine-entry-tool) — source for the
  btrfs-snapshot-overlay dracut module (GPL-3.0, ported with attribution)
- [d77void](https://sourceforge.net/projects/d77void) — reference for the Calamares
  runit module and musl patches
