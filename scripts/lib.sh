#!/usr/bin/env bash
# Shared helpers for Noctalia Void scripts.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
# shellcheck source=../config/defaults.sh
. "${ROOT}/config/defaults.sh"

BUILD_DIR="${BUILD_DIR:-${ROOT}/build}"
CACHE_DIR="${CACHE_DIR:-${BUILD_DIR}/cache}"
OUT_DIR="${OUT_DIR:-${BUILD_DIR}/out}"
REPO_DIR="${REPO_DIR:-${BUILD_DIR}/repo}"
VOID_PACKAGES_DIR="${VOID_PACKAGES_DIR:-${CACHE_DIR}/void-packages}"
VOID_MKLIVE_DIR="${VOID_MKLIVE_DIR:-${CACHE_DIR}/void-mklive}"
LIVE_DIR="${LIVE_DIR:-${BUILD_DIR}/live}"
KEY_DIR="${KEY_DIR:-${CACHE_DIR}/keys}"

log()  { printf '\033[1;34m==>\033[0m %s\n' "$*"; }
warn() { printf '\033[1;33m!!\033[0m %s\n' "$*" >&2; }
die()  { printf '\033[1;31mERROR:\033[0m %s\n' "$*" >&2; exit 1; }

need() {
    command -v "$1" >/dev/null 2>&1 || die "required command not found: $1"
}

ensure_dirs() {
    mkdir -p "${BUILD_DIR}" "${CACHE_DIR}" "${OUT_DIR}" "${REPO_DIR}" "${LIVE_DIR}" "${KEY_DIR}"
}

require_docker() {
    need docker
    docker info >/dev/null 2>&1 || die "Docker is not accessible for user $(id -un)"
}

# Run a privileged container with loop devices available. void-mklive needs
# /dev/loop* for the squashfs root and the EFI image; Docker does not create
# those nodes by default.
docker_privileged() {
    docker run --rm --privileged \
        -v "${ROOT}:${ROOT}" \
        -w "${ROOT}" \
        -e HOME=/root \
        "$@"
}

container_loop_init() {
    cat <<'EOF'
set -eu
for i in 0 1 2 3 4 5 6 7; do
    [ -e "/dev/loop${i}" ] || mknod "/dev/loop${i}" b 7 "${i}"
done
[ -e /dev/loop-control ] || mknod /dev/loop-control c 10 237
EOF
}

clone_or_update() {
    local url="$1" dir="$2" ref="${3:-}"
    if [ -d "${dir}/.git" ]; then
        log "Updating $(basename "${dir}")"
        git -C "${dir}" fetch --depth=1 origin "${ref:-HEAD}" >/dev/null 2>&1 || true
        git -C "${dir}" reset --hard FETCH_HEAD >/dev/null 2>&1 || true
    else
        log "Cloning ${url}"
        rm -rf "${dir}"
        if [ -n "${ref}" ]; then
            git clone --depth=1 --branch "${ref}" "${url}" "${dir}"
        else
            git clone --depth=1 "${url}" "${dir}"
        fi
    fi
}
