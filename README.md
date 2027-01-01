# ci-base-images

Prebuilt CI image for discord-bot's tox run: `python:<minor>-slim-bookworm` plus
`build-essential`, `git`, `ffmpeg` and `tox`. A job running in it skips
setup-python, `apt install` and `pip install tox`.

Why only discord-bot: setup is ~41% of its tox job but only 9-14s in the other
Python repos, so an image does not pay off there. See tnoff/terraform#375.

## Tags

Published to OCIR (public, anonymous pull) by `.github/workflows/cd.yml` for Python 3.13, 3.14 and 3.15:

- `<registry>/<namespace>/ci-base-images:3.X` is mutable and moves on every rebuild.
- `<registry>/<namespace>/ci-base-images:3.X-<sha>` is immutable, the commit that built it.

Rebuilt on every push to `main` and weekly (Monday 03:17 UTC) with `no-cache`,
so Debian and Python security updates land. Renovate bumps the base image digest.

### Spellcheck variant

`<registry>/<namespace>/ci-base-images:spellcheck` (mutable) and
`:spellcheck-<sha>` (immutable): `python:3.14-slim-bookworm` plus `aspell`,
`aspell-en`, `git` and `pyspelling`, for the github-workflows spellcheck job. Built
and rebuilt on the same schedule as the Python images. A job in it skips
setup-python, `apt install` and `pip install pyspelling`. Other aspell
dictionaries are not in it; a repo that needs one stays on the runner-native path.

### k8s-lint variant

`<registry>/<namespace>/ci-base-images:k8s-lint` (mutable) and `:k8s-lint-<sha>`
(immutable): `python:3.15-slim-bookworm` plus `kubeconform`, `kube-linter`,
`conftest`, `kustomize`, `pre-commit` and `git`, for tnoff/docker-apps' `pre-commit`
and `render` jobs. A job in it skips the release downloads from GitHub, setup-python
and `pip install pre-commit`. Tool versions are `ARG`s in `k8s-lint/Dockerfile`, kept
current by Renovate and kept in step with docker-apps' own `k8s-lint-tools` action.
Hook repos that pre-commit clones (yamllint) are still fetched at run time.

### k8s-tools variant (runs on OKE, linux/arm64)

`<registry>/<namespace>/ci-base-images:k8s-tools` (mutable) and `:k8s-tools-<sha>`
(immutable): `alpine` plus `bash`, `jq` and a checksum-verified `kubectl`, for the
post-deploy smoke Jobs in tnoff/docker-apps (`smoke/*`). It replaces `docker.io/alpine/k8s`,
a ~600 MB bundle of Go CLIs of which those scripts use only `kubectl` (about 74 MB here), so
the scanner's Go stdlib findings drop with it. Built and rebuilt on the same schedule as the
others. `kubectl` is pinned to the cluster's minor (`KUBECTL_VERSION` in
`k8s-tools/Dockerfile`; Renovate proposes patch bumps only). When the OKE version moves
(tnoff/terraform DEVELOPMENT.md, "OKE version bumps"), bump that minor by hand.
After every publish (push or the weekly rebuild) `cd.yml` dispatches `bump-image-pin` with source
`ci-base-images-k8s-tools`, and docker-apps opens a PR moving its `k8s-tools-<sha>` pin.

## Platform

**amd64 only, except `:k8s-tools`.** The Python, spellcheck and k8s-lint images run on GitHub x86
runners, not on OKE (ARM64); do not use them for anything that deploys to the cluster.
`:k8s-tools` is the opposite: it is **linux/arm64**, built natively on an arm64 runner, and is
meant for the cluster.

## Notes

- Push uses GitHub OIDC to OCI, no stored credential. The OCIR repo, push user and this repo's secrets and variables are defined in tnoff/terraform (`oci/`, `infra/repos.tf`).

- ffmpeg is Debian bookworm's 5.1, older than ubuntu-26.04's 6.1. discord-bot's
  tox suite passes on it for py313, py314 and py315.
