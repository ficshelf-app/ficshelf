# syntax=docker/dockerfile:1.7
FROM python:3.14-slim AS builder

ENV PIP_NO_CACHE_DIR=1 \
    PIP_DISABLE_PIP_VERSION_CHECK=1 \
    CLOAKBROWSER_CACHE_DIR=/cloakbrowser

RUN apt-get update && apt-get install -y --no-install-recommends \
        fonts-noto-color-emoji fonts-freefont-ttf fonts-unifont \
        fonts-ipafont-gothic fonts-wqy-zenhei fonts-tlwg-loma-otf \
        libnss3 libnssutil3 libsmime3 \
        libatk1.0-0 libatk-bridge2.0-0 libcups2 libdrm2 \
        libxcomposite1 libxdamage1 libxfixes3 libxrandr2 \
        libgbm1 libxkbcommon0 libpango-1.0-0 libcairo2 libasound2 \
    && rm -rf /var/lib/apt/lists/*

WORKDIR /build
COPY pyproject.toml ./
COPY ficfetch ./ficfetch

RUN pip install . \
    && python -m cloakbrowser install


FROM python:3.14-slim

ENV PYTHONUNBUFFERED=1 \
    CLOAKBROWSER_CACHE_DIR=/cloakbrowser \
    CLOAKBROWSER_AUTO_UPDATE=false

RUN apt-get update && apt-get install -y --no-install-recommends \
        fonts-noto-color-emoji fonts-freefont-ttf fonts-unifont \
        fonts-ipafont-gothic fonts-wqy-zenhei fonts-tlwg-loma-otf \
        libnss3 libnssutil3 libsmime3 \
        libatk1.0-0 libatk-bridge2.0-0 libcups2 libdrm2 \
        libxcomposite1 libxdamage1 libxfixes3 libxrandr2 \
        libgbm1 libxkbcommon0 libpango-1.0-0 libcairo2 libasound2 \
        ca-certificates curl \
    && rm -rf /var/lib/apt/lists/*

COPY --from=builder /usr/local/lib/python3.14/site-packages /usr/local/lib/python3.14/site-packages
COPY --from=builder /usr/local/bin /usr/local/bin
COPY --from=builder /cloakbrowser /cloakbrowser
COPY ficfetch /app/ficfetch

WORKDIR /app
EXPOSE 8000

HEALTHCHECK --interval=30s --timeout=5s --start_period=60s --retries=3 \
    CMD curl -fsS -o /dev/null http://127.0.0.1:8000/openapi.json || exit 1

CMD ["uvicorn", "ficfetch.main:app", "--host", "0.0.0.0", "--port", "8000"]
