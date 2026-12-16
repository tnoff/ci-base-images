# AGENTS.md

Orientation for AI agents and new contributors. What the image is and its tags are
in [README.md](README.md).

## Layout

| Path | Role |
|---|---|
| `python/Dockerfile` | The tox image, built per Python minor via `PYTHON_VERSION` |
| `spellcheck/Dockerfile` | The spellcheck image (aspell + pyspelling), one tag `:spellcheck` |
| `spellcheck/smoke.sh` | Smoke test run inside the spellcheck image: in `ci.yml` against a local build, in `cd.yml` against the published image |
| `k8s-lint/Dockerfile` | The docker-apps lint image (kubeconform, kube-linter, conftest, kustomize, pre-commit), one tag `:k8s-lint` |
| `k8s-lint/smoke.sh` | Offline smoke test of each tool, run like `spellcheck/smoke.sh` |
| `.github/workflows/ci.yml` | Pull requests: a change filter picks the images to build and secret-scan (no push); `CI result` aggregate |
| `.github/workflows/cd.yml` | Pushes to main, the weekly cron and manual runs: build and push to OCIR over GitHub OIDC, mirror to GitLab, publish the TechDocs |
| `.github/workflows/scheduled.yml` | Weekly Renovate and stale-branch cleanup |
| `mkdocs.yml`, `docs/` | The TechDocs site: symlinks to this README and AGENTS.md |

## Conventions

- **amd64 only.** The consumer is a GitHub x86 runner. Do not use this for anything that runs on OKE (ARM64).
- **Tags:** `:3.X` is mutable, `:3.X-<sha>` is immutable. Consumers pin the minor. The spellcheck and k8s-lint variants are `:spellcheck` / `:k8s-lint` (and `-<sha>`) in the same OCIR repo (no second repo, so no terraform change).
- **Changing the Python minors** means changing the matrix in both `ci.yml` and `cd.yml`, and discord-bot's `tox.ini`.
- **What gets pushed.** A merge to main pushes only the images whose directory changed (`python/`, `spellcheck/`, `k8s-lint/`); the weekly cron (Mondays) and a manual `cd.yml` run push all of them, the cron without a build cache so Debian and Python security updates land. There is no VERSION here: an image's `:<tag>-<sha>` names the commit that built it, and an unchanged image keeps the sha of its last build. A PR that edits `ci.yml` or `cd.yml` builds all three in CI.
- **Pushes are gated.** `cd.yml` passes each push job a `test_command` (the variant's `smoke.sh`, or inline checks for the Python image) that runs against the locally built image before anything is pushed, so a failing rebuild leaves the published tags as they were. A new variant needs its own `test_command`. The `smoke-*` jobs after the push stay as a check of the artifact a consumer pulls anonymously.
- **Pinned installs:** each image's pip package (`tox`, `pyspelling`, `pre-commit`) is pinned in that image's `requirements.txt`, which Renovate bumps through a PR whose CI builds and smoke-tests it. Transitive dependencies and apt packages still float with the weekly rebuild.
- **k8s-lint downloads are checksum-verified.** kubeconform, conftest and kustomize against the checksums file in their own release; kube-linter publishes none for its tarball, so `KUBE_LINTER_SHA256` in `k8s-lint/Dockerfile` is pinned by hand. A Renovate bump of `KUBE_LINTER_VERSION` therefore fails the build until that hash is updated (`curl -fsSL <tarball> | sha256sum`), on purpose.
- **Registry, push identity and this repo's secrets and variables** live in tnoff/terraform (`oci/oci.tf`, `oci/ocir-pushers.tf`, `oci/techdocs-publishers.tf`, `infra/repos.tf`), not here.
- Workflows pin tnoff/github-workflows by commit SHA with a `# <workflow>-vX.Y.Z` comment; Renovate moves them.
