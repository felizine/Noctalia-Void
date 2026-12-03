# Installing Noctalia Void

## Write the ISO

```sh
sudo dd if=noctalia-void-YYYYMMDD.iso of=/dev/sdX bs=4M status=progress oflag=sync
```

Or use [balenaEtcher](https://etcher.balena.io/) or any USB writer that
supports hybrid ISO/USB media.

## Live session

The image boots into the Noctalia desktop (Umbriel + Noctalia Shell).

- Live user: `live`
- Live password: `voidlinux`
- Root password: `voidlinux`

The live user has passwordless sudo. This is live-only; the installed system
does not keep it.

## Install

Calamares opens automatically. If it does not:

```sh
calamares
```

Or use the desktop launcher icon.

1. Choose your language and keyboard layout.
2. Select **Erase disk** and your swap preference.
3. Create your user.
4. Click **Install**.

The fallback TUI installer is also available:

```sh
sudo void-installer
```

## After installation

The system boots to the **Noctalia Greeter** login screen. Log in and the
Umbriel + Noctalia desktop starts.

Check that everything is healthy:

```sh
sv status greetd dbus elogind NetworkManager polkitd snapperd
pgrep -a umbriel
pgrep -a noctalia
btrfs subvolume list /
```

## Boot menu (Limine)

Noctalia Void uses **Limine**, not GRUB. The menu shows:

```text
Noctalia Void — 6.18.66_1
Snapshots
  Snapshot 5 — pre-upgrade 2026-12-03 14:00
  ...
```

Older kernels remain available after an upgrade. If a kernel update breaks
boot, select the previous entry.

## Upgrades and rollback

Use the snapshot-aware upgrade wrapper:

```sh
sudo noctalia-upgrade
```

This creates a pre-upgrade btrfs snapshot, runs `xbps-install -Su`, and
creates a post-upgrade snapshot. Each snapshot's matching kernel is captured
on the boot partition, so the Limine snapshot entry boots cleanly.

If an upgrade breaks the system:

1. Reboot.
2. Open the **Snapshots** submenu in Limine.
3. Boot the pre-upgrade snapshot (it boots read-write via a tmpfs overlay).
4. Restore:

```sh
sudo snapper rollback
```

For manual snapshots:

```sh
sudo noctalia-snapshot "description"
```

Timeline snapshots (hourly) are created automatically by the
`snapper-timed` service. They are not bootable from the menu (no captured
kernel) but can be restored with snapper.

## Updates

The project repository is configured in `/etc/xbps.d/20-noctalia.conf`.
Official Void musl repositories remain enabled.

```sh
sudo xbps-install -Su
```
