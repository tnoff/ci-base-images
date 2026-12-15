FROM python:3.15-slim-bookworm

# Spellcheck CI image: aspell, its English dictionary and pyspelling, so the
# github-workflows spellcheck job skips setup-python, apt and pip. git is here
# because actions/checkout falls back to a REST tarball without it. amd64 only
# (GitHub x86 runners, never OKE).
RUN apt-get update && \
    apt-get install -y --no-install-recommends aspell aspell-en git && \
    rm -rf /var/lib/apt/lists/*

# pyspelling is pinned in requirements.txt so Renovate reviews a bump; its transitive
# dependencies still float with each weekly rebuild.
COPY requirements.txt /tmp/requirements.txt
RUN pip install --no-cache-dir -r /tmp/requirements.txt && rm /tmp/requirements.txt
