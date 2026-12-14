#!/usr/bin/env bash
# Smoke test, run INSIDE the k8s-lint image:
#   docker run --rm -v "$PWD/k8s-lint:/smoke:ro" <image> bash /smoke/smoke.sh
# Proves each tool docker-apps' lint and render jobs call is present and runs,
# offline: a version line is not enough (a wrong-arch or truncated binary can
# still print nothing useful), so each one is given a small real input.
set -euo pipefail

kubeconform -v
kube-linter version
conftest --version
kustomize version
pre-commit --version
git --version

work="$(mktemp -d)"
cd "$work"

# kustomize: build a one-resource kustomization, expect the resource back.
mkdir kust
cat > kust/deploy.yaml <<'YML'
apiVersion: apps/v1
kind: Deployment
metadata:
  name: smoke
spec:
  selector:
    matchLabels: {app: smoke}
  template:
    metadata:
      labels: {app: smoke}
    spec:
      containers:
      - name: smoke
        image: registry.invalid/smoke:1.0.0
YML
cat > kust/kustomization.yaml <<'YML'
resources:
- deploy.yaml
YML
kustomize build kust | grep -q 'name: smoke' || { echo "::error::kustomize build lost the resource"; exit 1; }

# kube-linter: must run and judge the manifest (0 clean, 1 findings). Any other
# exit code is a broken binary.
set +e
kube-linter lint kust/deploy.yaml > lint.out 2>&1
rc=$?
set -e
if [ "$rc" -gt 1 ]; then
  echo "::error::kube-linter exited ${rc}"
  cat lint.out
  exit 1
fi

# kubeconform: local schema dir only, so no network. A kind with no schema is
# skipped, which still exercises argument parsing and the document reader.
kubeconform -schema-location "${work}/schemas" -ignore-missing-schemas -summary kust/deploy.yaml

# conftest: a Rego v1 policy (needs conftest >= 0.58, the reason for the pin).
mkdir policy
cat > policy/smoke.rego <<'REGO'
package main

deny contains msg if {
	input.kind == "Bad"
	msg := "bad kind"
}
REGO
printf 'kind: Good\n' > good.yaml
printf 'kind: Bad\n' > bad.yaml
conftest test --policy policy good.yaml
set +e
out="$(conftest test --policy policy bad.yaml 2>&1)"
rc=$?
set -e
if [ "$rc" -ne 1 ] || ! grep -q 'bad kind' <<<"$out"; then
  echo "::error::conftest did not deny the bad document (exit ${rc})"
  echo "$out"
  exit 1
fi

# pre-commit: a local `language: system` hook, the kind docker-apps uses, in a
# throwaway repo. Proves git, pre-commit and the hook runner work together.
git init -q hooks
cd hooks
git config user.email smoke@invalid
git config user.name smoke
cat > .pre-commit-config.yaml <<'YML'
repos:
- repo: local
  hooks:
  - id: smoke
    name: smoke
    language: system
    entry: kubeconform -v
    pass_filenames: false
    always_run: true
YML
git add .
pre-commit run --all-files

echo "smoke test passed"
