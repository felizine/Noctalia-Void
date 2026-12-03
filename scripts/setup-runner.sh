#!/usr/bin/env bash
# Install and start a GitHub Actions self-hosted runner for this repository.
set -euo pipefail
# shellcheck source=lib.sh
. "$(dirname "$0")/lib.sh"

RUNNER_DIR="${RUNNER_DIR:-${HOME}/actions-runner-noctalia-void}"
RUNNER_NAME="${RUNNER_NAME:-$(hostname)-noctalia-void}"
RUNNER_LABELS="${RUNNER_LABELS:-self-hosted,linux,x64,noctalia-void,docker,kvm}"

need curl
need tar
docker info >/dev/null 2>&1 || die "Docker must be usable by $(id -un)"
[ -r /dev/kvm ] || warn "/dev/kvm is not readable; VM tests will not use KVM"

if [ -n "${RUNNER_VERSION:-}" ]; then
    version="${RUNNER_VERSION}"
else
    version="$(curl -fsSL https://api.github.com/repos/actions/runner/releases/latest \
        | sed -n 's/.*"tag_name": *"v\([^"]*\)".*/\1/p' | head -1)"
    [ -n "${version}" ] || die "could not determine the latest runner version; set RUNNER_VERSION"
fi

token="${RUNNER_TOKEN:-}"
if [ -z "${token}" ] && gh auth status >/dev/null 2>&1; then
    token="$(gh api -X POST "repos/${GITHUB_REPO}/actions/runners/registration-token" --jq .token)"
fi
if [ -z "${token}" ]; then
    cat >&2 <<EOF
A runner registration token is required.

Either authenticate gh and re-run:
  gh auth login -h github.com
  make runner

or copy a token from:
  https://github.com/${GITHUB_REPO}/settings/actions/runners/new
and run:
  RUNNER_TOKEN=<token> make runner
EOF
    exit 1
fi

mkdir -p "${RUNNER_DIR}"
cd "${RUNNER_DIR}"

archive="actions-runner-linux-x64-${version}.tar.gz"
if [ ! -f "${archive}" ]; then
    log "Downloading self-hosted runner ${version}"
    curl -fL -o "${archive}" \
        "https://github.com/actions/runner/releases/download/v${version}/${archive}"
fi
tar xzf "${archive}"

log "Configuring runner ${RUNNER_NAME}"
./config.sh \
    --url "https://github.com/${GITHUB_REPO}" \
    --token "${token}" \
    --name "${RUNNER_NAME}" \
    --labels "${RUNNER_LABELS}" \
    --unattended \
    --replace

if command -v sudo >/dev/null 2>&1; then
    log "Installing/starting the runner service (sudo may prompt)"
    sudo ./svc.sh install "$(id -un)"
    sudo ./svc.sh start
    sudo ./svc.sh status || true
else
    warn "sudo not available; start the runner manually with: ${RUNNER_DIR}/run.sh"
fi

cat <<EOF

Runner installed at ${RUNNER_DIR}

Security note: this is a persistent self-hosted runner for a public
repository. The project workflow only runs on workflow_dispatch and version
tags, and must never be changed to run untrusted fork pull requests.
EOF
