# AGENTS.md

Orientation for AI agents and new contributors. What the image is and its tags are
in [README.md](README.md).

## Layout

| Path | Role |
|---|---|
| `python/Dockerfile` | The tox image, built per Python minor via `PYTHON_VERSION` |
| `spellcheck/Dockerfile` | The spellcheck image (aspell + pyspelling), one tag `:spellcheck` |
| `spellcheck/smoke.sh` | Smoke test run inside the spellcheck image: in `ci.yml` against a local build, in `build.yml` against the published image |
| `k8s-lint/Dockerfile` | The docker-apps lint image (kubeconform, kube-linter, conftest, kustomize, pre-commit), one tag `:k8s-lint` |
| `k8s-lint/smoke.sh` | Offline smoke test of each tool, run like `spellcheck/smoke.sh` |
| `.github/workflows/ci.yml` | Pull requests: build and secret-scan each minor (no push), `CI result` aggregate |
| `.github/workflows/build.yml` | Pushes to main and the weekly cron: build and push to OCIR over GitHub OIDC |
| `.github/workflows/scheduled.yml` | Weekly Renovate and stale-branch cleanup |

## Conventions

- **amd64 only.** The consumer is a GitHub x86 runner. Do not use this for anything that runs on OKE (ARM64).
- **Tags:** `:3.X` is mutable, `:3.X-<sha>` is immutable. Consumers pin the minor. The spellcheck and k8s-lint variants are `:spellcheck` / `:k8s-lint` (and `-<sha>`) in the same OCIR repo (no second repo, so no terraform change).
- **Changing the Python minors** means changing the matrix in both `ci.yml` and `build.yml`, and discord-bot's `tox.ini`.
- **Pushes are gated.** `build.yml` passes each push job a `test_command` (the variant's `smoke.sh`, or inline checks for the Python image) that runs against the locally built image before anything is pushed, so a failing rebuild leaves the published tags as they were. A new variant needs its own `test_command`. The `smoke-*` jobs after the push stay as a check of the artifact a consumer pulls anonymously.
- **Pinned installs:** each image's pip package (`tox`, `pyspelling`, `pre-commit`) is pinned in that image's `requirements.txt`, which Renovate bumps through a PR whose CI builds and smoke-tests it. Transitive dependencies and apt packages still float with the weekly rebuild.
- **k8s-lint downloads are checksum-verified.** kubeconform, conftest and kustomize against the checksums file in their own release; kube-linter publishes none for its tarball, so `KUBE_LINTER_SHA256` in `k8s-lint/Dockerfile` is pinned by hand. A Renovate bump of `KUBE_LINTER_VERSION` therefore fails the build until that hash is updated (`curl -fsSL <tarball> | sha256sum`), on purpose.
- **Registry, push identity and this repo's secrets and variables** live in tnoff/terraform (`oci/oci.tf`, `oci/ocir-pushers.tf`, `infra/repos.tf`), not here.
- Workflows pin tnoff/github-workflows by commit SHA with a `# <workflow>-vX.Y.Z` comment; Renovate moves them.
