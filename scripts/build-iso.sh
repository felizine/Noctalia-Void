#!/usr/bin/env bash
# Build the Noctalia Void hybrid ISO with void-mklive.
set -euo pipefail
# shellcheck source=lib.sh
. "$(dirname "$0")/lib.sh"

require_docker
ensure_dirs

[ -d "${VOID_MKLIVE_DIR}/.git" ] || clone_or_update "https://github.com/void-linux/void-mklive.git" "${VOID_MKLIVE_DIR}" master
# The Noctalia session needs input/network/storage group access before
# elogind has created a seat for the live session.
if [ -f "${VOID_MKLIVE_DIR}/dracut/vmklive/adduser.sh" ]; then
    # Replace the whole line: repeated builds must not append groups.
    sed -i 's|^chroot ${NEWROOT} useradd .*|chroot ${NEWROOT} useradd -m -c $USERNAME -G audio,video,wheel,input,network,storage -s $USERSHELL $USERNAME|' \
        "${VOID_MKLIVE_DIR}/dracut/vmklive/adduser.sh"
fi
[ -d "${VOID_PACKAGES_DIR}/.git" ] || die "run scripts/build-packages.sh first"

# Prepare the live rootfs overlay: live configs + Calamares configuration.
rm -rf "${LIVE_DIR}"
mkdir -p "${LIVE_DIR}"
cp -a "${ROOT}/live/." "${LIVE_DIR}/"
mkdir -p "${LIVE_DIR}/etc/calamares"
cp -a "${ROOT}/calamares/." "${LIVE_DIR}/etc/calamares/"
# Calamares only searches its compiled module directory at runtime.
mkdir -p "${LIVE_DIR}/usr/lib/calamares/modules"
cp -a "${ROOT}/calamares/modules/limine" "${LIVE_DIR}/usr/lib/calamares/modules/limine"
rm -rf "${LIVE_DIR}/etc/calamares/modules/limine"
mkdir -p "${LIVE_DIR}/etc/default"
cp -f "${ROOT}/packages/calamares/files/libc-locales" "${LIVE_DIR}/etc/default/libc-locales"

# Include the standard Void TUI installer as a fallback.
mkdir -p "${LIVE_DIR}/usr/bin"
sed "s/@@MKLIVE_VERSION@@/${PROJECT_SLUG}/" \
    "${VOID_MKLIVE_DIR}/installer.sh" > "${LIVE_DIR}/usr/bin/void-installer"
chmod 0755 "${LIVE_DIR}/usr/bin/void-installer"

# Local repositories do not need to be signed; the ISO build uses a file://
# repository. Release signing is applied only to the public repository.

ISO_NAME="${ISO_NAME:-${PROJECT_SLUG}-$(date -u +%Y%m%d).iso}"
ISO_PATH="${OUT_DIR}/${ISO_NAME}"
ISO_PACKAGES="${ISO_PACKAGES:-${PACKAGES}}"

log "Building ${ISO_NAME}"
docker run --rm --privileged \
    -v "${ROOT}:${ROOT}" \
    -v "${REPO_DIR}:${REPO_DIR}:ro" \
    -w "${VOID_MKLIVE_DIR}" \
    -e XBPS_ARCH="${ARCH}" \
    "${MKLIVE_IMAGE}" \
    /bin/sh -c '
        set -eu
        '"$(container_loop_init)"'
        ./mklive.sh \
            -a '"${ARCH}"' \
            -r '"${VOID_REPO}"' \
            -r '"${REPO_DIR}"' \
            -o "'"${ISO_PATH}"'" \
            -T "'"${PROJECT_NAME}"'" \
            -I "'"${LIVE_DIR}"'" \
            -x "'"${LIVE_DIR}/usr/local/sbin/noctalia-live-postsetup"'" \
            -p "'"${ISO_PACKAGES}"'" \
            -S "'"${SERVICES}"'" \
            -s xz \
            -i xz \
            -k us \
            -l en_US.UTF-8 \
            -C "live.user=live live.shell=/bin/bash"
    '

log "ISO ready: ${ISO_PATH}"
sha256sum "${ISO_PATH}" | tee "${ISO_PATH}.sha256"
