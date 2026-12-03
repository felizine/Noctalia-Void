# Architecture

## Base

- Void Linux `x86_64-musl`
- runit
- Linux kernel from the Void `linux` package
- Void official musl repository plus a project xbps repository

## Desktop stack

- **Umbriel** — Wayland compositor (wlroots 0.20)
- **Noctalia Shell** — desktop shell
- **Luciole** — file manager
- **Noctalia Greeter** — greetd greeter
- `xdg-desktop-portal-umbriel` — screen capture/screenshot portal backend
- PipeWire + WirePlumber, NetworkManager, BlueZ, UPower, elogind, polkit
- XWayland for X11 applications

## Live image

`greetd` uses `initial_session` to start `/usr/local/bin/live-session` as the
`live` user. That script:

1. sets `XDG_RUNTIME_DIR` and session variables,
2. installs the live-only Umbriel autostart list,
3. starts Umbriel through `start-umbriel`.

Umbriel autostarts `pipewire`, `noctalia`, and `/usr/local/bin/live-installer`.
The installer wrapper waits for the Wayland socket and runs Calamares through
passwordless sudo (provided by the standard Void live user setup).

Logging out of the live session leaves `greetd` running its
`default_session`: Noctalia Greeter. This makes the greeter testable without
installing.

## Installed system

Calamares:

1. partitions and mounts the target,
2. copies the pristine live rootfs from `/run/rootfsbase`,
3. writes machine-id, fstab and locale configuration,
4. generates the initramfs with dracut,
5. creates the user,
6. enables runit services,
7. installs **Limine** with the custom `limine` Calamares module,
8. removes Calamares from the target,
9. runs `noctalia-finalize` to write the installed greetd/greeter state
   and the snapper configuration.

The target boots to Noctalia Greeter. The greeter launches
`/usr/bin/noctalia-greeter-session`; after authentication, greetd starts
`umbriel.desktop` via `start-umbriel`.

## Filesystem layout

```text
UEFI:  [BIOS boot 8M] [FAT32 /boot 2G] [btrfs root]
BIOS:  [FAT32 /boot 2G] [btrfs root]        (msdos table)
btrfs subvolumes: @  @home  @log  @cache
```

`/boot` is FAT32 because **Limine only reads FAT12/16/32 and ISO9660**. The
kernel and initramfs must live there for both UEFI and BIOS boots. The root is
btrfs (`compress=zstd`, `noatime`) so the system can be snapshotted and rolled
back. `@log` and `@cache` are nested subvolumes, so logs and package caches
survive a rollback of `@`.

## Limine

Limine is installed for both UEFI and BIOS:

- **UEFI:** copy `BOOTX64.EFI` to `/boot/EFI/BOOT`, add an `efibootmgr`
  entry (with a fallback to the removable-media path), write
  `/boot/limine.conf`.
- **BIOS:** `limine bios-install` to the disk (MBR on msdos, BIOS boot
  partition on GPT).

`limine-update` regenerates `/boot/limine.conf`:

- one entry per kernel in `/boot/vmlinuz-*`,
- a `/Snapshots` submenu with one entry per snapshot captured by
  `noctalia-snapshot`,
- `rootflags=subvol=@` (detected from the mounted root).

`/etc/kernel.d/post-install/90-limine` and `post-remove/90-limine` regenerate
the menu automatically after kernel changes. Old kernels remain bootable.

## Snapshots and rollback

The btrfs snapshot does not contain the kernel (`/boot` is a separate FAT32
partition). `noctalia-snapshot` pairs the two at snapshot time:

1. `snapper -c root create --print-number -d "<description>"`,
2. copy the currently installed kernel and initramfs to
   `/boot/snapshots/<N>/`,
3. run `limine-update` to add the `/Snapshots` menu entry.

Because the captured kernel matches the modules inside the snapshot, the
snapshot entry boots cleanly.

Read-only snapshots boot through a tmpfs overlay: the
`btrfs-snapshot-overlay` dracut module (ported from
[limine-entry-tool](https://gitlab.com/Zesko/limine-entry-tool)) detects a
read-only `/.../snapshot` root at pre-pivot and mounts overlayfs over it.
Boot the snapshot, verify it works, then restore with snapper.

Helpers:

- `noctalia-snapshot "<description>"` — snapshot + kernel capture.
- `noctalia-upgrade` — pre-upgrade snapshot, then `xbps-install -Su`.
- The `snapper-timed` runit service creates hourly timeline snapshots and
  cleans old ones.

`limine-update` keeps at most `MAX_SNAPSHOT_ENTRIES` (default 8) snapshot
boot directories on `/boot`; pruning removes only the kernel copies, never
the btrfs snapshots. Timeline snapshots without a captured kernel are not
bootable from the menu but remain restorable with snapper.

## Package repository

The six project packages are built with `xbps-src` in a Void musl container:

- `noctalia-shell`
- `umbriel`
- `luciole`
- `noctalia-greeter`
- `xdg-desktop-portal-umbriel`
- `calamares`

Packages are published from the `xbps-repo` branch. The ISO contains a copy
of the repository public key once release signing is enabled.
