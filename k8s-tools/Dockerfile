# Tools for the post-deploy smoke Jobs that run IN the OKE cluster (tnoff/docker-apps, smoke/*):
# kubectl, bash and jq. It replaces docker.io/alpine/k8s, a ~600 MB toolbox of Go CLIs
# (helm, eksctl, aws and more) of which the smoke scripts use only kubectl: every one of
# those binaries carried its own copy of the Go stdlib findings.
#
# Unlike the other images in this repo this one is linux/arm64: it runs on OKE (Ampere A1),
# not on a GitHub x86 runner. cd.yml builds it natively on an arm64 runner.
#
# kubectl must stay within one minor of the cluster (OKE runs 1.37.x, see tnoff/terraform
# DEVELOPMENT.md "OKE version bumps"). Renovate only proposes patch releases of the minor
# pinned here; move the minor by hand when the cluster moves.
FROM alpine:3.25@sha256:deacde40308b959536d03736c06b3d40e090189155a25fe244ec5c606cf9dc2e AS fetch

# renovate: datasource=github-releases depName=kubernetes/kubernetes extractVersion=^v(?<version>.*)$
ARG KUBECTL_VERSION=1.37.4
ARG TARGETARCH

RUN apk add --no-cache curl

# The binary is checked against the sha256 Kubernetes publishes next to it: that catches a
# corrupt or truncated download, not a compromised release.
WORKDIR /dl
RUN set -eux; \
    base="https://dl.k8s.io/release/v${KUBECTL_VERSION}/bin/linux/${TARGETARCH}"; \
    curl -fsSLO "${base}/kubectl"; \
    echo "$(curl -fsSL "${base}/kubectl.sha256")  kubectl" | sha256sum -c -; \
    install -m 0755 kubectl /out-kubectl

FROM alpine:3.25@sha256:deacde40308b959536d03736c06b3d40e090189155a25fe244ec5c606cf9dc2e

# bash: the smoke scripts are bash. jq: hathor's post-deploy.sh. ca-certificates: kubectl
# calls out to the API server with the in-cluster CA, but a future script may fetch over https.
# The rest of what the scripts use (date, tail, tr, grep, sleep, timeout) is busybox.
#
# `apk upgrade` first: the alpine image tag lags the Alpine package repos (alpine:3.23 shipped
# busybox r30 and OpenSSL 3.5.9 while the repos had r34 and 3.5.10), and the scanner reports
# those as HIGH (busybox, ssl_client, libssl3, libcrypto3). The weekly no-cache rebuild keeps it
# current.
RUN apk upgrade --no-cache && apk add --no-cache bash jq ca-certificates

COPY --from=fetch /out-kubectl /usr/local/bin/kubectl
