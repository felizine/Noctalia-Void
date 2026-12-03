#!/bin/sh
# Headless Noctalia Void install — tests the full installed-system pipeline
# without depending on Calamares GUI input.
# Partitions a blank disk, copies the live rootfs, configures, and installs
# Limine. Run inside the live VM as root.
set -eu

DISK="${DISK:-/dev/vda}"
TARGET=/mnt/target
KERNEL_VER="${KERNEL_VER:-$(ls /usr/lib/modules/ | head -1)}"

log() { printf '==> %s\n' "$*"; }
die() { printf 'ERROR: %s\n' "$*" >&2; exit 1; }

[ -b "${DISK}" ] || die "disk not found: ${DISK}"

# ---------------------------------------------------------------- partition
log "partitioning ${DISK} (GPT: bios-grub + FAT32 /boot + btrfs root)"
sfdisk --wipe always "${DISK}" <<EOF
label: gpt
,8M,21686148-6449-6E6F-744E-656564454649
,2G,C12A7328-F81F-11D2-BA4B-00A0C93EC93B
,3G,0FC63DAF-8483-4772-8E79-3D69D8477DE4
EOF
sleep 2

ESP_DEV="${DISK}2"
ROOT_DEV="${DISK}3"
ROOT_UUID="$(blkid -s UUID -o value "${ROOT_DEV}")"
ESP_UUID="$(blkid -s UUID -o value "${ESP_DEV}")"
[ -n "${ROOT_UUID}" ] || die "no root UUID"
[ -n "${ESP_UUID}" ] || die "no ESP UUID"

# ---------------------------------------------------------------- format
log "formatting FAT32 /boot and btrfs root"
mkfs.fat -F32 -n NOCTALIA_BOOT "${ESP_DEV}"
mkfs.btrfs -f -L root "${ROOT_DEV}"

# ---------------------------------------------------------------- subvolumes
log "creating btrfs subvolumes (@ @home @log @cache)"
mkdir -p "${TARGET}"
mount "${ROOT_DEV}" "${TARGET}"
btrfs subvolume create "${TARGET}/@"
btrfs subvolume create "${TARGET}/@home"
btrfs subvolume create "${TARGET}/@log"
btrfs subvolume create "${TARGET}/@cache"
umount "${TARGET}"

# ---------------------------------------------------------------- mount
log "mounting target with subvol=@"
mount -o subvol=@ "${ROOT_DEV}" "${TARGET}"
mkdir -p "${TARGET}/home" "${TARGET}/var/log" "${TARGET}/var/cache" "${TARGET}/boot"
mount -o subvol=@home "${ROOT_DEV}" "${TARGET}/home"
mount -o subvol=@log "${ROOT_DEV}" "${TARGET}/var/log"
mount -o subvol=@cache "${ROOT_DEV}" "${TARGET}/var/cache"
mount "${ESP_DEV}" "${TARGET}/boot"

# ---------------------------------------------------------------- rootfs
log "mounting pristine rootfs from LiveOS"
if ! grep -q ' /run/rootfsbase ' /proc/mounts; then
    mkdir -p /run/squashfs /run/rootfsbase
    if ! grep -q ' /run/squashfs ' /proc/mounts; then
        mount -t squashfs -o loop,ro /run/initramfs/live/LiveOS/squashfs.img /run/squashfs
    fi
    LOOP="$(losetup -f --show -r /run/squashfs/LiveOS/rootfs.img)"
    mount -o ro "${LOOP}" /run/rootfsbase
fi
[ -d /run/rootfsbase/usr ] || die "rootfsbase is empty"

log "copying rootfs to target"
rsync -a --exclude /proc --exclude /sys --exclude /dev --exclude /run \
    /run/rootfsbase/ "${TARGET}/"

# ---------------------------------------------------------------- fstab
log "writing fstab"
cat > "${TARGET}/etc/fstab" <<EOF
UUID=${ESP_UUID} /boot vfat defaults,umask=0077 0 2
UUID=${ROOT_UUID} / btrfs defaults,noatime,compress=zstd,subvol=@ 0 1
EOF

# ---------------------------------------------------------------- identity
log "creating user and configuring system"
chroot "${TARGET}" useradd -m -c "Noctalia User" -G wheel,audio,video,input,network,storage -s /bin/bash noctalia 2>/dev/null || true
echo "noctalia:N0ct4l1aV01d" | chroot "${TARGET}" chpasswd -c SHA512
echo "root:N0ct4l1aV01d" | chroot "${TARGET}" chpasswd -c SHA512

echo noctalia-void > "${TARGET}/etc/hostname"
printf 'LANG=en_US.UTF-8\n' > "${TARGET}/etc/locale.conf"
ln -sf /usr/share/zoneinfo/America/New_York "${TARGET}/etc/localtime"

# ---------------------------------------------------------------- services
log "enabling runit services"
for svc in dbus elogind NetworkManager polkitd bluetoothd greetd chronyd acpid qemu-ga snapperd snapper-timed; do
    if [ -d "${TARGET}/etc/sv/${svc}" ]; then
        ln -sf "/etc/sv/${svc}" "${TARGET}/etc/runit/runsvdir/default/${svc}"
    fi
done

# ---------------------------------------------------------------- snapper
log "configuring snapper"
if [ -f "${TARGET}/usr/share/snapper/config-templates/default" ]; then
    mkdir -p "${TARGET}/etc/snapper/configs"
    cp "${TARGET}/usr/share/snapper/config-templates/default" "${TARGET}/etc/snapper/configs/root"
fi
chroot "${TARGET}" btrfs subvolume create /.snapshots 2>/dev/null || true

# ---------------------------------------------------------------- pseudofs
log "mounting /proc /sys /dev in target"
mount --rbind /dev "${TARGET}/dev"
mount --make-rslave "${TARGET}/dev"
mount -t proc proc "${TARGET}/proc"
mount -t sysfs sys "${TARGET}/sys"

# ---------------------------------------------------------------- initramfs
log "generating initramfs with dracut (${KERNEL_VER})"
chroot "${TARGET}" dracut --force "/boot/initramfs-${KERNEL_VER}.img" "${KERNEL_VER}"

# ---------------------------------------------------------------- greeter
log "configuring greetd and Noctalia Greeter"
cat > "${TARGET}/etc/greetd/config.toml" <<'EOF'
[terminal]
vt = 7

[default_session]
command = "/usr/bin/noctalia-greeter-session"
user = "greeter"
EOF

if [ -f "${TARGET}/usr/lib/security/pam_elogind.so" ] && \
   [ -f "${TARGET}/etc/pam.d/greetd" ] && \
   ! grep -Rq 'pam_elogind.so' "${TARGET}/etc/pam.d" 2>/dev/null; then
    printf '\nsession required pam_elogind.so\n' >> "${TARGET}/etc/pam.d/greetd"
fi

chroot "${TARGET}" groupadd -r greeter 2>/dev/null || true
chroot "${TARGET}" useradd -r -d /var/lib/noctalia-greeter -s /bin/false -g greeter -G video,input greeter 2>/dev/null || true
install -d -m 0750 "${TARGET}/var/lib/noctalia-greeter"
GREETER_UID="$(stat -c %u "${TARGET}/var/lib/noctalia-greeter" 2>/dev/null || echo 992)"
GREETER_GID="$(stat -c %g "${TARGET}/var/lib/noctalia-greeter" 2>/dev/null || echo 991)"
chown "${GREETER_UID}:${GREETER_GID}" "${TARGET}/var/lib/noctalia-greeter"
cat > "${TARGET}/var/lib/noctalia-greeter/greeter.toml" <<'EOF'
[session]
default = "Umbriel"

[appearance]
scheme = "Noctalia"
EOF
chown "${GREETER_UID}:${GREETER_GID}" "${TARGET}/var/lib/noctalia-greeter/greeter.toml"

# ---------------------------------------------------------------- clean live
log "removing live-only files from target"
rm -rf "${TARGET}/etc/calamares"
rm -rf "${TARGET}/usr/lib/calamares/modules/limine"
rm -f "${TARGET}/usr/share/noctalia-void/live-umbriel.toml"
rm -f "${TARGET}/etc/xdg/autostart/noctalia-live-installer.desktop"
rm -f "${TARGET}/etc/sudoers.d/99-void-live"
rm -rf "${TARGET}/home/live"

# ---------------------------------------------------------------- limine
log "installing Limine"
chroot "${TARGET}" /usr/local/sbin/limine-update

mkdir -p "${TARGET}/boot/EFI/BOOT"
cp "${TARGET}/usr/share/limine/BOOTX64.EFI" "${TARGET}/boot/EFI/BOOT/BOOTX64.EFI"
cp "${TARGET}/boot/limine.conf" "${TARGET}/boot/EFI/BOOT/limine.conf"

if command -v efibootmgr >/dev/null 2>&1 && [ -d /sys/firmware/efi ]; then
    efibootmgr -c -d "${DISK}" -p 2 -L "Noctalia Void" \
        -l '\EFI\BOOT\BOOTX64.EFI' 2>/dev/null \
        || log "warning: efibootmgr failed; fallback path installed"
fi

# ---------------------------------------------------------------- finish
log "syncing and unmounting"
sync
umount "${TARGET}/proc" 2>/dev/null || umount -l "${TARGET}/proc"
umount "${TARGET}/sys" 2>/dev/null || umount -l "${TARGET}/sys"
umount -R "${TARGET}/dev" 2>/dev/null || umount -l "${TARGET}/dev"
umount "${TARGET}/boot" 2>/dev/null || umount -l "${TARGET}/boot"
umount "${TARGET}/var/cache" 2>/dev/null || umount -l "${TARGET}/var/cache"
umount "${TARGET}/var/log" 2>/dev/null || umount -l "${TARGET}/var/log"
umount "${TARGET}/home" 2>/dev/null || umount -l "${TARGET}/home"
umount "${TARGET}" 2>/dev/null || umount -l "${TARGET}"

log "install complete — reboot to test"
