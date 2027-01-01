#!/usr/bin/env bash
# Smoke test, run INSIDE the k8s-tools image:
#   docker run --rm -v "$PWD/k8s-tools:/smoke:ro" <image> bash /smoke/smoke.sh
# Proves every tool the post-deploy.sh scripts in tnoff/docker-apps (smoke/*) call is present
# and works, offline. A version line is not enough (a wrong-arch binary can still fail at
# exec), so the busybox applets and jq are given small real inputs.
set -euo pipefail

kubectl version --client
bash --version | head -1
jq --version

# Right architecture: the image runs on OKE, which is arm64.
want="${WANT_ARCH:-}"
if [ -n "${want}" ]; then
  have="$(uname -m)"
  [ "${have}" = "${want}" ] || { echo "arch ${have}, want ${want}"; exit 1; }
fi

# jq, as hathor's script uses it (select by name prefix, active count).
out="$(printf '%s' '{"items":[{"metadata":{"name":"hathor-sync-1"},"status":{"active":1}},{"metadata":{"name":"other"},"status":{}}]}' \
  | jq -r '.items[] | select(.metadata.name | startswith("hathor-sync-")) | select((.status.active // 0) > 0) | .metadata.name')"
[ "${out}" = "hathor-sync-1" ] || { echo "jq: got '${out}'"; exit 1; }

# The busybox applets the scripts lean on.
date -u +%H:%M:%S > /dev/null
[ "$(date +%s)" -gt 0 ]
[ "$(printf 'a\nb\n' | tr '\n' ' ')" = "a b " ]
printf 'x\ny\nz\n' | tail -n 2 | grep -q -E -- '^y$'
timeout 2 sleep 0.1

# kubectl reads flags and prints client-side output without a cluster.
kubectl config view -o json > /dev/null

echo "k8s-tools smoke OK"
