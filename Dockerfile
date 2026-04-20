# ── GLM-OCR — Dockerfile (Hugging Face Spaces) ────────────────────────────
#
# HF Spaces builds this automatically when you push to your Space repo.
# No local Docker needed — HF handles the build and hosting.
# ──────────────────────────────────────────────────────────────────────────

FROM pytorch/pytorch:2.2.0-cuda12.1-cudnn8-runtime

# ── System deps ────────────────────────────────────────────────────────────
RUN apt-get update && apt-get install -y --no-install-recommends \
    libgl1-mesa-glx \
    libglib2.0-0 \
    curl \
 && rm -rf /var/lib/apt/lists/*

# ── Workdir ────────────────────────────────────────────────────────────────
WORKDIR /app

# ── Python deps ────────────────────────────────────────────────────────────
COPY requirements.txt ./
RUN pip install --no-cache-dir -r requirements.txt

# ── Copy source (flat structure) ───────────────────────────────────────────
COPY main.py ocr_engine.py ./
COPY frontend/ ./frontend/

# ── Model weights download at first startup (not baked into image) ─────────
# HF Spaces caches ~/.cache/huggingface across restarts on paid tiers.
# On the free tier the model (~1-2 GB) re-downloads on each cold start.

# ── Expose & run (HF Spaces requires port 7860) ────────────────────────────
EXPOSE 7860
CMD ["uvicorn", "main:app", "--host", "0.0.0.0", "--port", "7860"]
