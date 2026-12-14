ARG PYTHON_VERSION=3.14
FROM python:${PYTHON_VERSION}-slim-bookworm

# discord-bot CI image: the system deps and tox that its tox run needs, so the
# job skips setup-python, apt and `pip install tox`. amd64 only (GitHub x86
# runners, never OKE).
RUN apt-get update && \
    apt-get install -y --no-install-recommends build-essential git ffmpeg && \
    rm -rf /var/lib/apt/lists/*

# tox is pinned in requirements.txt so Renovate reviews a bump; its transitive
# dependencies still float with each weekly rebuild.
COPY requirements.txt /tmp/requirements.txt
RUN pip install --no-cache-dir -r /tmp/requirements.txt && rm /tmp/requirements.txt
