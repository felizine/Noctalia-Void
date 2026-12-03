# Installing Noctalia Void

> Work in progress. The live ISO and installer are still under development.

## Write the ISO

```sh
sudo dd if=noctalia-void-YYYYMMDD.iso of=/dev/sdX bs=4M status=progress oflag=sync
```

Or use any image writer that supports hybrid ISO/USB media.

## Live session

The live image boots into Umbriel + Noctalia and starts Calamares.

- Live user: `live`
- Live password: `voidlinux`
- Root password: `voidlinux`

The live user has passwordless sudo, as on standard Void live media. This is
live-only; the installed system does not keep it.

## Install

1. Calamares opens automatically. If it does not, run `calamares` from a
   terminal or use the desktop launcher.
2. Choose language, keyboard and disk.
3. Create your user. The installer enables `wheel`, audio, video, input,
   network and storage groups.
4. Install and reboot.

The fallback TUI installer is available as `void-installer`.

## Boot menu

Noctalia Void installs **Limine**, not GRUB. The menu contains one entry per
installed kernel:

```text
Noctalia Void — 6.18.1
Noctalia Void — 6.18.0
```

Older kernels remain available after an upgrade. If a kernel update breaks
boot, select the previous entry. Userspace-only breakage is not solved by
kernel versioning; btrfs snapshot entries are planned for a later release.

## After installation

Log in through Noctalia Greeter. The default session is Umbriel and the shell
starts automatically.

Useful commands:

```sh
sv status greetd dbus elogind NetworkManager polkitd
umbriel --version
noctalia --version
limine-update
```

## Updates

The project repository is configured in `/etc/xbps.d/20-noctalia.conf`.
Official Void musl repositories remain enabled.

```sh
sudo xbps-install -Su
```

The package repository must be signed and its public key installed before it
is suitable for general use. Until then, use `--allow-unsigned` only in a test
VM.
