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
9. runs `noctalia-finalize` to write the installed greetd/greeter state.

The target boots to Noctalia Greeter. The greeter launches
`/usr/bin/noctalia-greeter-session`; after authentication, greetd starts
`umbriel.desktop` via `start-umbriel`.

## Limine

Limine is installed for both UEFI and BIOS:

- **FAT32 `/boot`:** Calamares creates a hybrid GPT layout with a small BIOS
  boot partition, a 1 GiB FAT32 boot partition mounted at `/boot`, and the
  ext4 root. Limine cannot reliably read ext4, so kernels and initramfs must
  live on the FAT32 `/boot` partition for both UEFI and BIOS.
- **UEFI:** copy `BOOTX64.EFI` to `/boot/EFI/BOOT`, add an `efibootmgr` entry,
  write `/boot/limine.conf`.
- **BIOS:** `limine bios-install` to the disk and BIOS boot partition. Limine
  reads the kernel and initramfs from the FAT32 `/boot` partition.

`limine-update` scans the FAT32 `/boot/vmlinuz-*` files and writes one menu
entry per kernel, using `boot():` paths.
`/etc/kernel.d/post-install/90-limine` and `post-remove/90-limine` regenerate
the menu automatically. Old kernels remain bootable.

Kernel versioning is a safety net for kernel/initramfs regressions. Full
userspace rollback will use btrfs snapshots in a later release.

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
