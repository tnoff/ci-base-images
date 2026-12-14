#!/usr/bin/env bash
# Smoke test, run INSIDE the spellcheck image:
#   docker run --rm -v "$PWD/spellcheck:/smoke:ro" <image> bash /smoke/smoke.sh
# Proves the pieces the github-workflows spellcheck job needs are present and
# wired together: git, aspell with an English dictionary, and pyspelling that
# both passes clean text and fails (exit 1, naming the word) on a misspelling.
set -euo pipefail

git --version
pyspelling --version
aspell dump dicts | grep -qx 'en' || { echo "::error::aspell has no 'en' dictionary"; exit 1; }

work="$(mktemp -d)"
cd "$work"
cat > spellcheck.yml <<'YML'
matrix:
- name: Markdown
  sources: ['*.md']
  aspell:
    lang: en
  pipeline:
  - pyspelling.filters.markdown:
YML

echo 'This sentence is spelled correctly.' > good.md
pyspelling -c spellcheck.yml --name Markdown

rm good.md
echo 'This sentense has a misspelling.' > bad.md
set +e
out="$(pyspelling -c spellcheck.yml --name Markdown 2>&1)"
rc=$?
set -e
if [ "$rc" -ne 1 ] || ! grep -qx 'sentense' <<<"$out"; then
  echo "::error::pyspelling did not flag the misspelling (exit ${rc})"
  echo "$out"
  exit 1
fi
echo "smoke test passed"
