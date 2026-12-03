#!/usr/bin/env bash
# Boot a Noctalia Void ISO in QEMU/KVM.
set -euo pipefail
# shellcheck source=lib.sh
. "$(dirname "$0")/lib.sh"

need qemu-system-x86_64
need qemu-img

VM_DIR="${VM_DIR:-${BUILD_DIR}/vm}"
mkdir -p "${VM_DIR}"

ISO="${ISO:-$(ls -1t "${OUT_DIR}"/*.iso 2>/dev/null | head -1 || true)}"
[ -n "${ISO}" ] && [ -f "${ISO}" ] || die "no ISO found in ${OUT_DIR}; run make iso"

FIRMWARE="${FIRMWARE:-uefi}"          # uefi | bios
DISPLAY_MODE="${DISPLAY_MODE:-vnc}"   # vnc | gtk
VNC_DISPLAY="${VNC_DISPLAY:-1}"
MEM="${MEM:-4096}"
SMP="${SMP:-4}"
BOOT="${BOOT:-iso}"                  # iso | disk
QGA="${QGA:-0}"                      # 1 = expose the QEMU guest agent

QGA_ARGS=()
if [ "${QGA}" = "1" ]; then
    QGA_ARGS=(
        -device virtio-serial
        -chardev "socket,path=${VM_DIR}/qga.sock,server=on,wait=off,id=qga0"
        -device "virtserialport,chardev=qga0,name=org.qemu.guest_agent.0"
    )
fi

DISK="${DISK:-${VM_DIR}/disk.qcow2}"
if [ ! -f "${DISK}" ]; then
    log "Creating ${DISK}"
    qemu-img create -f qcow2 "${DISK}" 30G
fi

ACCEL=()
if [ -r /dev/kvm ]; then
    ACCEL=(-enable-kvm -cpu host)
else
    warn "/dev/kvm not readable; using software emulation"
    ACCEL=(-cpu max)
fi

MACHINE=(-machine q35)
FIRMWARE_ARGS=()
if [ "${FIRMWARE}" = "uefi" ]; then
    OVMF_CODE=""
    for candidate in \
        /usr/share/edk2/x64/OVMF_CODE.4m.fd \
        /usr/share/OVMF/OVMF_CODE.fd \
        /usr/share/edk2/ovmf/OVMF_CODE.fd; do
        [ -f "${candidate}" ] && { OVMF_CODE="${candidate}"; break; }
    done
    [ -n "${OVMF_CODE}" ] || die "OVMF firmware not found; install edk2-ovmf or use FIRMWARE=bios"

    OVMF_VARS="${VM_DIR}/OVMF_VARS.fd"
    if [ ! -f "${OVMF_VARS}" ]; then
        for candidate in \
            /usr/share/edk2/x64/OVMF_VARS.4m.fd \
            /usr/share/OVMF/OVMF_VARS.fd \
            /usr/share/edk2/ovmf/OVMF_VARS.fd; do
            [ -f "${candidate}" ] && { cp "${candidate}" "${OVMF_VARS}"; break; }
        done
    fi
    [ -f "${OVMF_VARS}" ] || die "OVMF variables template not found"
    FIRMWARE_ARGS=(
        -drive "if=pflash,format=raw,readonly=on,file=${OVMF_CODE}"
        -drive "if=pflash,format=raw,file=${OVMF_VARS}"
    )
else
    MACHINE=(-machine pc)
fi

DISPLAY_ARGS=(-display none -vnc "127.0.0.1:${VNC_DISPLAY}")
VGA_ARGS=(-device virtio-vga)
if [ "${DISPLAY_MODE}" = "gtk" ]; then
    DISPLAY_ARGS=(-display gtk,gl=on)
    VGA_ARGS=(-device virtio-vga-gl)
fi

BOOT_ARGS=(-boot order=d)
[ "${BOOT}" = "disk" ] && BOOT_ARGS=(-boot order=c)

CDROM_ARGS=(-drive "file=${ISO},media=cdrom,readonly=on,format=raw")
if [ "${NO_ISO:-0}" = "1" ] || { [ "${BOOT}" = "disk" ] && [ "${NO_ISO:-auto}" != "0" ]; }; then
    CDROM_ARGS=()
fi

SERIAL_LOG="${VM_DIR}/serial.log"
MONITOR_SOCK="${VM_DIR}/monitor.sock"
rm -f "${MONITOR_SOCK}"

log "Booting ${ISO}"
log "Firmware: ${FIRMWARE}; display: ${DISPLAY_MODE}; disk: ${DISK}"
if [ "${DISPLAY_MODE}" = "vnc" ]; then
    log "VNC: 127.0.0.1:${VNC_DISPLAY} (display :${VNC_DISPLAY})"
    log "Serial log: ${SERIAL_LOG}"
fi

exec qemu-system-x86_64 \
    "${ACCEL[@]}" \
    "${MACHINE[@]}" \
    "${FIRMWARE_ARGS[@]}" \
    "${VGA_ARGS[@]}" \
    "${DISPLAY_ARGS[@]}" \
    -m "${MEM}" -smp "${SMP}" \
    -name "Noctalia Void" \
    -vga none \
    "${CDROM_ARGS[@]}" \
    -drive "file=${DISK},if=virtio,format=qcow2" \
    -netdev "user,id=net0,hostfwd=tcp::2222-:22" \
    -device virtio-net-pci,netdev=net0 \
    -device qemu-xhci -device usb-tablet \
    "${QGA_ARGS[@]}" \
    "${BOOT_ARGS[@]}" \
    -serial "file:${SERIAL_LOG}" \
    -monitor "unix:${MONITOR_SOCK},server,nowait"
