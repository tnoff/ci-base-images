# docker-apps CI image: the binaries its pre-commit hooks (kubeconform, conftest,
# kube-linter) and render job (kustomize) expect on PATH, plus Python and
# pre-commit. A job in it skips the release downloads, setup-python and
# `pip install pre-commit`, and no longer depends on GitHub release downloads at
# job start. amd64 only (GitHub x86 runners, never OKE).
#
# Versions match docker-apps' .github/actions/k8s-lint-tools and its render job;
# keep them in step with DEVELOPMENT.md there.
ARG PYTHON_VERSION=3.15

FROM python:${PYTHON_VERSION}-slim-bookworm AS fetch

# renovate: datasource=github-releases depName=yannh/kubeconform
ARG KUBECONFORM_VERSION=0.8.0
# renovate: datasource=github-releases depName=stackrox/kube-linter
ARG KUBE_LINTER_VERSION=0.8.3
# conftest must be >= 0.58 for the Rego v1 syntax used in docker-apps' policy/.
# renovate: datasource=github-releases depName=open-policy-agent/conftest
ARG CONFTEST_VERSION=0.71.1
# renovate: datasource=github-releases depName=kubernetes-sigs/kustomize extractVersion=^kustomize/v(?<version>.*)$
ARG KUSTOMIZE_VERSION=5.7.1

# bash with pipefail, so a failed checksum in a pipeline fails the build.
SHELL ["/bin/bash", "-o", "pipefail", "-c"]

RUN apt-get update && \
    apt-get install -y --no-install-recommends ca-certificates curl && \
    rm -rf /var/lib/apt/lists/*

# Every download is checked before it is unpacked. kubeconform, conftest and
# kustomize publish a checksums file in the same release, which catches a
# corrupt or swapped asset but not a compromised release. kube-linter publishes
# no checksum for the tarball (only a Sigstore bundle for the raw binary), so its
# hash is pinned here: bumping KUBE_LINTER_VERSION without updating this fails
# the build on purpose, which is the review step.
ARG KUBE_LINTER_SHA256=1a6d8419b11971372971fdbc22682b684ebfb7cf1c39591662d1b6ca736c41df

WORKDIR /dl
RUN set -eux; \
    mkdir /out; \
    \
    base="https://github.com/yannh/kubeconform/releases/download/v${KUBECONFORM_VERSION}"; \
    f=kubeconform-linux-amd64.tar.gz; \
    curl -fsSLO "${base}/${f}"; \
    curl -fsSL "${base}/CHECKSUMS" | grep -E " \*?${f}\$" | sha256sum -c -; \
    tar -xzf "${f}" -C /out kubeconform; \
    \
    f=kube-linter-linux.tar.gz; \
    curl -fsSLO "https://github.com/stackrox/kube-linter/releases/download/v${KUBE_LINTER_VERSION}/${f}"; \
    echo "${KUBE_LINTER_SHA256}  ${f}" | sha256sum -c -; \
    tar -xzf "${f}" -C /out kube-linter; \
    \
    base="https://github.com/open-policy-agent/conftest/releases/download/v${CONFTEST_VERSION}"; \
    f="conftest_${CONFTEST_VERSION}_Linux_x86_64.tar.gz"; \
    curl -fsSLO "${base}/${f}"; \
    curl -fsSL "${base}/checksums.txt" | grep -E " \*?${f}\$" | sha256sum -c -; \
    tar -xzf "${f}" -C /out conftest; \
    \
    base="https://github.com/kubernetes-sigs/kustomize/releases/download/kustomize/v${KUSTOMIZE_VERSION}"; \
    f="kustomize_v${KUSTOMIZE_VERSION}_linux_amd64.tar.gz"; \
    curl -fsSLO "${base}/${f}"; \
    curl -fsSL "${base}/checksums.txt" | grep -E " \*?${f}\$" | sha256sum -c -; \
    tar -xzf "${f}" -C /out kustomize

FROM python:${PYTHON_VERSION}-slim-bookworm

# git: actions/checkout and pre-commit both need it.
RUN apt-get update && \
    apt-get install -y --no-install-recommends git && \
    rm -rf /var/lib/apt/lists/*

COPY --from=fetch --chmod=0755 /out/kubeconform /out/kube-linter /out/conftest /out/kustomize /usr/local/bin/

# Pinned in requirements.txt so Renovate reviews a bump; its transitive
# dependencies still float with each weekly rebuild.
COPY requirements.txt /tmp/requirements.txt
RUN pip install --no-cache-dir -r /tmp/requirements.txt && rm /tmp/requirements.txt
