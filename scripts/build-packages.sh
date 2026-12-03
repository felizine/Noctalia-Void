#!/usr/bin/env bash
# Build the Noctalia Void xbps packages inside a Void musl container.
set -euo pipefail
# shellcheck source=lib.sh
. "$(dirname "$0")/lib.sh"

require_docker
ensure_dirs

clone_or_update "https://github.com/void-linux/void-packages.git" "${VOID_PACKAGES_DIR}" master

PACKAGES_TO_BUILD="${PACKAGES_TO_BUILD:-${PACKAGE_TEMPLATES}}"

log "Installing project package templates"
mkdir -p "${VOID_PACKAGES_DIR}/srcpkgs"
for pkg in ${PACKAGES_TO_BUILD}; do
    [ -d "${ROOT}/packages/${pkg}" ] || die "missing template: packages/${pkg}"
    rm -rf "${VOID_PACKAGES_DIR}/srcpkgs/${pkg}"
    cp -a "${ROOT}/packages/${pkg}" "${VOID_PACKAGES_DIR}/srcpkgs/${pkg}"
done

log "Building packages (this is the long step)"
docker run --rm --privileged \
    -v "${ROOT}:${ROOT}" \
    -w "${VOID_PACKAGES_DIR}" \
    -e XBPS_ARCH="${ARCH}" \
    -e XBPS_ALLOW_CHROOT_BREAKOUT=1 \
    "${VOID_MUSL_IMAGE}" \
    /bin/sh -c '
        set -eu
        echo "repository='"${VOID_REPO}"'" > /etc/xbps.d/00-repository-main.conf
        xbps-install -S
        xbps-install -Syu xbps -y
        xbps-install -Syu -y
        xbps-install -y base-devel bash git curl tar xz

        if [ ! -x ./xbps-src ]; then
            echo "xbps-src not found" >&2
            exit 1
        fi
        if [ ! -d masterdir ]; then
            ./xbps-src binary-bootstrap
        fi

        for pkg in '"${PACKAGES_TO_BUILD}"'; do
            echo "==> building ${pkg}"
            ./xbps-src -f pkg "${pkg}"
        done
    '

log "Collecting packages into ${REPO_DIR}"
mkdir -p "${REPO_DIR}"
find "${VOID_PACKAGES_DIR}/hostdir/binpkgs" -maxdepth 1 -type f \
    \( -name '*.xbps' -o -name '*.sig2' -o -name '*-repodata' \) \
    -exec cp -f {} "${REPO_DIR}/" \;

# Refresh repository metadata. Signed repositories are added in a later
# release step; the local ISO build uses xbps-install --allow-unsigned.
docker run --rm --privileged \
    -v "${ROOT}:${ROOT}" \
    "${VOID_MUSL_IMAGE}" \
    /bin/sh -c '
        set -eu
        echo "repository='"${VOID_REPO}"'" > /etc/xbps.d/00-repository-main.conf
        xbps-install -S >/dev/null 2>&1 || true
        xbps-install -y xbps >/dev/null 2>&1 || true
        cd "'"${REPO_DIR}"'"
        xbps-rindex -a ./*.xbps
    '

log "Built packages:"
ls -lh "${REPO_DIR}"
