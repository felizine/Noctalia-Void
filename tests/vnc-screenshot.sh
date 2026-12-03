#!/bin/sh
# Capture the running QEMU VM display through the HMP monitor socket.
set -eu
SOCK="${1:-build/vm/monitor.sock}"
OUT="${2:-build/vm/screen.png}"

case "${OUT}" in
    *.png) PPM="${OUT%.png}.ppm" ;;
    *) PPM="${OUT}.ppm" ;;
esac

printf 'screendump %s\n' "${PPM}" | socat - UNIX-CONNECT:"${SOCK}" >/dev/null
sleep 1

if command -v magick >/dev/null 2>&1; then
    magick "${PPM}" "${OUT}"
    rm -f "${PPM}"
else
    echo "saved ${PPM} (install ImageMagick to convert to PNG)" >&2
fi
