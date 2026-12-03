# Testing

## Boot the live ISO

```sh
make test-boot
```

Defaults:

- UEFI via OVMF
- 4 GiB RAM, 4 vCPU
- VNC on `127.0.0.1:1`
- disk at `build/vm/disk.qcow2`
- serial log at `build/vm/serial.log`

Connect with any VNC client:

```sh
vncviewer 127.0.0.1:1
```

Or use a local GTK window:

```sh
DISPLAY_MODE=gtk make test-boot
```

BIOS mode:

```sh
FIRMWARE=bios make test-boot
```

Boot the installed disk instead of the ISO:

```sh
BOOT=disk make test-boot
```

## Headless install (no GUI interaction required)

The `tests/headless-install.sh` script partitions a blank disk, copies the
live rootfs, configures the system, and installs Limine — all from the
command line. Push it into the live VM via the QEMU guest agent and run it
to verify the full installed-system pipeline without clicking through
Calamares.

## Install checklist

- [ ] Live desktop appears.
- [ ] Calamares starts automatically.
- [ ] Install completes (Calamares or headless script).
- [ ] Reboot goes to the Limine menu.
- [ ] Installed system boots to Noctalia Greeter.
- [ ] Login reaches the Noctalia desktop.
- [ ] `btrfs subvolume list /` shows `@`, `@home`, `@log`, `@cache`.
- [ ] `pgrep -a umbriel` and `pgrep -a noctalia` are running.
- [ ] Luciole launches.
- [ ] PipeWire and WirePlumber are running.
- [ ] NetworkManager has connectivity.
- [ ] Snapper config exists (`/etc/snapper/configs/root`).
- [ ] `noctalia-snapshot` creates a snapshot and adds a boot entry.
- [ ] Snapshot boots from the Limine menu.
- [ ] No live artifacts remain (`/etc/calamares`, `/home/live`).
- [ ] BIOS install boots via Limine from the MBR.
