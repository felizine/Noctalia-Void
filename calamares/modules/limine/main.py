"""Install Limine on the Calamares target.

Calamares' stock bootloader module only knows GRUB, systemd-boot, rEFInd and
shim. Noctalia Void uses Limine so the boot menu can keep older kernels.
"""

import os
import subprocess

import libcalamares


def _output(*args):
    try:
        return subprocess.check_output(args, text=True, stderr=subprocess.DEVNULL).strip()
    except (OSError, subprocess.CalledProcessError):
        return ""


def _disk_for(device):
    if not device:
        return ""
    name = _output("lsblk", "-s", "-r", "-no", "NAME", device)
    if not name:
        return ""
    return "/dev/" + name.splitlines()[-1].strip()


def run():
    root = libcalamares.globalstorage.value("rootMountPoint")
    if not root:
        return ("Limine installation failed", "No root mount point in global storage.")

    firmware = "efi" if os.path.exists("/sys/firmware/efi") else "bios"
    root_source = _output("findmnt", "-n", "-o", "SOURCE", root)
    root_uuid = _output("findmnt", "-n", "-o", "UUID", root)
    root_opts = _output("findmnt", "-n", "-o", "OPTIONS", root)
    disk = _disk_for(root_source)

    args = [
        "/usr/local/sbin/limine-install-target",
        "--firmware", firmware,
        "--root-uuid", root_uuid,
        "--root-opts", root_opts,
    ]
    if disk:
        args += ["--disk", disk]

    if firmware == "efi":
        esp_mount = os.path.join(root, "boot")
        esp_source = _output("findmnt", "-n", "-o", "SOURCE", esp_mount)
        if not esp_source:
            return (
                "Limine installation failed",
                "The FAT32 boot partition is not mounted at /boot.",
            )
        esp_disk = _disk_for(esp_source)
        esp_part = _output("lsblk", "-no", "PARTN", esp_source).splitlines()
        args += ["--esp-dir", "/boot"]
        if esp_disk:
            args += ["--esp-disk", esp_disk]
        if esp_part:
            args += ["--esp-part", esp_part[0].strip()]

    libcalamares.utils.debug("Limine command: " + " ".join(args))
    result = libcalamares.utils.target_env_call(args)
    if result != 0:
        return (
            "Limine installation failed",
            "The Limine installer returned exit code {}. "
            "See the Calamares log for details.".format(result),
        )

    # efibootmgr inside the target can fail when efivarfs is not writable
    # through the chroot. Create the NVRAM entry from the live host instead.
    if firmware == "efi" and esp_disk and esp_part:
        try:
            subprocess.run(
                ["efibootmgr", "-c", "-d", esp_disk, "-p", str(esp_part[0]),
                 "-L", "Noctalia Void", "-l", r"\EFI\BOOT\BOOTX64.EFI"],
                check=False,
                stdout=subprocess.DEVNULL,
                stderr=subprocess.DEVNULL,
            )
        except OSError:
            pass

    libcalamares.globalstorage.insert("bootLoader", {"installPath": disk, "type": "limine"})
    return None
