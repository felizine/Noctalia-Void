#!/usr/bin/env bash
# Build the cached Void musl package-builder image.
set -euo pipefail
# shellcheck source=lib.sh
. "$(dirname "$0")/lib.sh"

require_docker
log "Building ${BUILDER_IMAGE}"
docker build -t "${BUILDER_IMAGE}" -f "${ROOT}/docker/builder.Dockerfile" "${ROOT}"
