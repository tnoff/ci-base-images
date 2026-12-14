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
- **Registry, push identity and this repo's secrets and variables** live in tnoff/terraform (`oci/oci.tf`, `oci/ocir-pushers.tf`, `infra/repos.tf`), not here.
- Workflows pin tnoff/github-workflows by commit SHA with a `# <workflow>-vX.Y.Z` comment; Renovate moves them.
