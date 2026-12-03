#!/usr/bin/env bash
# Build an unmodified Void musl ISO. This validates the container/loop/ISO
# pipeline before the Noctalia packages are added.
set -euo pipefail
# shellcheck source=lib.sh
. "$(dirname "$0")/lib.sh"

require_docker
ensure_dirs
[ -d "${VOID_MKLIVE_DIR}/.git" ] || clone_or_update "https://github.com/void-linux/void-mklive.git" "${VOID_MKLIVE_DIR}" master

ISO_PATH="${OUT_DIR}/void-stock-x86_64-musl.iso"

log "Building stock Void musl ISO"
docker run --rm --privileged \
    -v "${ROOT}:${ROOT}" \
    -w "${VOID_MKLIVE_DIR}" \
    -e XBPS_ARCH="${ARCH}" \
    "${MKLIVE_IMAGE}" \
    /bin/sh -c '
        set -eu
        '"$(container_loop_init)"'
        ./mklive.sh \
            -a '"${ARCH}"' \
            -r '"${VOID_REPO}"' \
            -o "'"${ISO_PATH}"'" \
            -T "Void Linux stock test" \
            -s xz -i xz
    '

log "Stock ISO ready: ${ISO_PATH}"
sha256sum "${ISO_PATH}" | tee "${ISO_PATH}.sha256"
