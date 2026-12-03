# Self-hosted runner

The ISO is built on the owner's machine. GitHub-hosted runners do not have the
required privileged Docker/loop-device environment, and the image build is
large.

## Security

A persistent self-hosted runner attached to a **public** repository is a
remote-code-execution risk if untrusted workflows are allowed to run. This
project therefore:

- only triggers the workflow on `workflow_dispatch` and `v*` tags,
- does not use `pull_request` or `pull_request_target`,
- keeps the runner labels private to this repository.

Do not add fork-PR triggers to `.github/workflows/build-iso.yml` without
sandboxing or an ephemeral runner.

## Install

1. Authenticate `gh`:

   ```sh
   gh auth login -h github.com
   ```

2. Install and start the runner:

   ```sh
   make runner
   ```

   Or pass a token from
   `https://github.com/felizine/Noctalia-Void/settings/actions/runners/new`:

   ```sh
   RUNNER_TOKEN=<token> make runner
   ```

The runner is installed at `~/actions-runner-noctalia-void` and uses the
labels:

```text
self-hosted, linux, x64, noctalia-void, docker, kvm
```

## Requirements

The runner service user must have:

- membership in the `docker` group,
- read access to `/dev/kvm`,
- write access to the workspace and about 25 GB free disk.

## Run a build

Open **Actions → Build Noctalia Void ISO → Run workflow**.

The job runs `make packages` and `make iso` on the runner, uploads the ISO
artifact, and creates a release when run from a `v*` tag.
