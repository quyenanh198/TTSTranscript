# syntax=docker/dockerfile:1

# ---- stage: web-build ---------------------------------------------------
# Builds the React/Vite frontend into static assets (frontend/dist).
FROM node:22-slim AS web-build
WORKDIR /app/frontend
COPY frontend/package.json frontend/package-lock.json ./
RUN npm ci
COPY frontend/ ./
RUN npm run build

# ---- stage: runtime -----------------------------------------------------
# FastAPI backend serves both the API and the built SPA (see backend/app/main.py).
# The desktop launcher (pywebview window) is not used in the container; uvicorn
# runs the same app.main:app directly.
FROM python:3.12-slim AS runtime
WORKDIR /app

# ffmpeg: audio conversion/extraction for TTS pipelines and faster-whisper input.
RUN apt-get update \
    && apt-get install -y --no-install-recommends ffmpeg \
    && rm -rf /var/lib/apt/lists/*

COPY requirements.txt ./
RUN pip install --no-cache-dir -r requirements.txt

COPY backend/ backend/
COPY --from=web-build /app/frontend/dist frontend/dist

# App resolves all user data under TTS_STUDIO_DATA (see backend/app/config.py).
# macmini-hub compose mounts the two dirs that must persist as separate volumes
# (/models, /output), so link them into the data dir. Settings + job DB under
# /data stay in the container layer — job history resets on recreate.
ENV TTS_STUDIO_DATA=/data \
    TTS_STUDIO_ALLOWED_HOSTS=* \
    PYTHONPATH=/app/backend \
    PYTHONUNBUFFERED=1
RUN mkdir -p /models /output /data \
    && ln -s /models /data/models \
    && ln -s /output /data/output

EXPOSE 8000
CMD ["uvicorn", "app.main:app", "--host", "0.0.0.0", "--port", "8000"]
