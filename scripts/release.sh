#!/usr/bin/env bash
# Build artifacts and optionally publish a GitHub release.
set -euo pipefail
# shellcheck source=lib.sh
. "$(dirname "$0")/lib.sh"

TAG="${TAG:-v$(date -u +%Y.%m.%d)}"

"${ROOT}/scripts/build-packages.sh"
"${ROOT}/scripts/build-iso.sh"

mapfile -t ISO_FILES < <(find "${OUT_DIR}" -maxdepth 1 -type f -name '*.iso' | sort)
[ "${#ISO_FILES[@]}" -gt 0 ] || die "no ISO produced"

echo "Artifacts:"
for iso in "${ISO_FILES[@]}"; do
    sha256sum "${iso}" | tee "${iso}.sha256"
done

if [ "${PUBLISH:-0}" != "1" ]; then
    log "Build complete. Re-run with PUBLISH=1 to create a GitHub release."
    exit 0
fi

gh auth status >/dev/null 2>&1 || die "gh is not authenticated; run gh auth login"

if gh release view "${TAG}" >/dev/null 2>&1; then
    log "Uploading to existing release ${TAG}"
    gh release upload "${TAG}" "${ISO_FILES[@]}" "${ISO_FILES[@]/%/.sha256}" --clobber
else
    log "Creating release ${TAG}"
    gh release create "${TAG}" \
        "${ISO_FILES[@]}" "${ISO_FILES[@]/%/.sha256}" \
        --title "Noctalia Void ${TAG}" \
        --notes "Built from $(git -C "${ROOT}" rev-parse --short HEAD)." \
        --generate-notes
fi
