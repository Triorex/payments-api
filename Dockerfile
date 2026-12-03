# payments-api: multi-stage build on Chainguard (Wolfi) images.
# Builder has pip and a shell; the runtime image has neither, runs as nonroot (65532),
# and ships near-zero known CVEs. Bases are pinned by digest; Dependabot (docker) updates them.

FROM cgr.dev/chainguard/python:latest-dev@sha256:79cf63d11b9c9b0858e6b73eeff5a80d258ee590b99407cb4dd4690a90b257fc AS builder
ENV PYTHONDONTWRITEBYTECODE=1 PIP_DISABLE_PIP_VERSION_CHECK=1 PIP_NO_CACHE_DIR=1
WORKDIR /app
RUN python -m venv /app/venv
COPY requirements.txt .
# --require-hashes: every package must match the hash in the lock, or the build fails.
RUN /app/venv/bin/pip install --require-hashes --no-deps -r requirements.txt \
 && /app/venv/bin/pip uninstall --yes pip
# The runtime never installs packages, so pip (and the setuptools code it vendors) is removed:
# Trivy flagged CVE-2025-47273 in pip's vendored setuptools; not shipping a package manager fixes the class.

FROM cgr.dev/chainguard/python:latest@sha256:54479ac01996bc9a46d6766cbc7986d7f33f53cd57b1d50fba7b288ee7f06a2d
LABEL org.opencontainers.image.title="payments-api" \
      org.opencontainers.image.vendor="Triorex" \
      org.opencontainers.image.licenses="MIT"
ENV PYTHONDONTWRITEBYTECODE=1 PYTHONUNBUFFERED=1 PATH="/app/venv/bin:$PATH"
WORKDIR /app
COPY --from=builder /app/venv /app/venv
COPY app/ ./app/
USER 65532:65532
EXPOSE 8080
ENTRYPOINT ["python", "-m", "uvicorn", "app.main:app", "--host", "0.0.0.0", "--port", "8080", "--no-server-header", "--proxy-headers"]
