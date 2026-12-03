# Testing

## Build tests

```sh
make packages
ls build/repo
```

Check that xbps-src produced every expected `.xbps` file.

## Live boot

```sh
make iso
make test-boot
```

The VM script uses QEMU/KVM with:

- 4 GiB RAM, 4 vCPU
- virtio disk and network
- UEFI (OVMF) by default, or `FIRMWARE=bios`
- VNC on `127.0.0.1:1` for headless runs, or a GTK window

Acceptance:

- Noctalia desktop appears.
- `pipewire`, `noctalia`, `umbriel` are running.
- Calamares starts automatically.
- Logging out shows Noctalia Greeter.

## Installer

Use a blank 30 GB disk:

```sh
make test-boot DISK=build/test-disk.qcow2
```

Then complete Calamares:

1. erase the disk,
2. choose a user and password,
3. install,
4. reboot into the installed disk.

Installed-system checks:

```sh
sv status greetd dbus elogind NetworkManager polkitd
pgrep -a umbriel
pgrep -a noctalia
xbps-query -l | grep -E 'noctalia|umbriel|luciole'
ls /boot/limine/limine.conf
```

Limine checks:

- The menu lists the installed kernel.
- `limine-update` is present and executable.
- Installing a second kernel adds a second entry.
- Selecting the older kernel boots successfully.

## What must not exist on the target

- `/etc/calamares`
- `/usr/share/noctalia-void/live-umbriel.toml`
- live auto-login settings in `/etc/greetd/config.toml`
- passwordless sudo for the live user

## Automated screenshots

`vncdotool` and `tesseract` are used by the installer test helper to capture
pages and verify titles. Manual VNC is always available as a fallback.
