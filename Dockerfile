
# syntax=docker/dockerfile:1

# ── Stage 1: Build documentation ─────────────────────────────────────────────
FROM python:3.12-slim AS builder

ENV PIP_DISABLE_PIP_VERSION_CHECK=1 \
    PIP_NO_CACHE_DIR=1 \
    PYTHONDONTWRITEBYTECODE=1 \
    PYTHONUNBUFFERED=1

WORKDIR /app

RUN pip install --no-cache-dir zensical

COPY zensical.toml ./
COPY docs/ ./docs/

RUN zensical build --clean --strict


# ── Stage 2: Minimal static web server ───────────────────────────────────────
FROM busybox:1.36.1-musl AS runner

WORKDIR /docs

COPY --from=builder /app/site/ ./

EXPOSE 3001

CMD ["httpd", "-f", "-p", "3001", "-h", "/docs"]
