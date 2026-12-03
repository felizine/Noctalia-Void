# VM tests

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

Connect to the VNC display with any VNC client:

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

## Capture a screenshot without a VNC client

The QEMU monitor socket is at `build/vm/monitor.sock`:

```sh
printf 'screendump build/vm/screen.ppm\n' | socat - UNIX-CONNECT:build/vm/monitor.sock
magick build/vm/screen.ppm build/vm/screen.png
```

Then open `build/vm/screen.png`.

## Installer test checklist

- [ ] Live desktop appears without a TTY.
- [ ] Calamares starts automatically.
- [ ] Logout shows Noctalia Greeter.
- [ ] Greeter login returns to Umbriel.
- [ ] Calamares erases a blank disk and installs.
- [ ] Reboot goes to the Limine menu.
- [ ] Installed system boots to Greeter.
- [ ] Login reaches the Noctalia desktop.
- [ ] `pgrep -a umbriel` and `pgrep -a noctalia` are present.
- [ ] Luciole launches.
- [ ] PipeWire/WirePlumber are running.
- [ ] NetworkManager has connectivity.
- [ ] `/etc/calamares` and `/usr/share/noctalia-void/live-umbriel.toml` are absent.
- [ ] Limine menu lists the installed kernel.
- [ ] Installing a second kernel adds a second Limine entry.
- [ ] The older kernel boots.

## Automated installer test

A `vncdotool`-based helper will be added once the first manual install is
stable. Keep the VNC display at 1280×800 for deterministic coordinates.
