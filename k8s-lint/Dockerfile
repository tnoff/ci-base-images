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

RUN apt-get update && \
    apt-get install -y --no-install-recommends ca-certificates curl && \
    rm -rf /var/lib/apt/lists/*

WORKDIR /out
RUN set -eux; \
    curl -fsSL "https://github.com/yannh/kubeconform/releases/download/v${KUBECONFORM_VERSION}/kubeconform-linux-amd64.tar.gz" | tar -xz kubeconform; \
    curl -fsSL "https://github.com/stackrox/kube-linter/releases/download/v${KUBE_LINTER_VERSION}/kube-linter-linux.tar.gz" | tar -xz kube-linter; \
    curl -fsSL "https://github.com/open-policy-agent/conftest/releases/download/v${CONFTEST_VERSION}/conftest_${CONFTEST_VERSION}_Linux_x86_64.tar.gz" | tar -xz conftest; \
    curl -fsSL "https://github.com/kubernetes-sigs/kustomize/releases/download/kustomize/v${KUSTOMIZE_VERSION}/kustomize_v${KUSTOMIZE_VERSION}_linux_amd64.tar.gz" | tar -xz kustomize

FROM python:${PYTHON_VERSION}-slim-bookworm

# git: actions/checkout and pre-commit both need it.
RUN apt-get update && \
    apt-get install -y --no-install-recommends git && \
    rm -rf /var/lib/apt/lists/*

COPY --from=fetch --chmod=0755 /out/kubeconform /out/kube-linter /out/conftest /out/kustomize /usr/local/bin/

RUN pip install --no-cache-dir pre-commit
