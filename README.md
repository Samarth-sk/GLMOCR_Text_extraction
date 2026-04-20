---
title: GLM OCR
emoji: 📄
colorFrom: indigo
colorTo: purple
sdk: docker
app_port: 7860
pinned: false
---

# GOT-OCR 2.0 — Self-Hosted OCR Engine

> A full-stack portfolio project: self-hosted OCR backend powered by **General OCR Theory (GOT-OCR 2.0)**, a 580M-param vision-language model trained end-to-end for document understanding.

### 🔗 [Live Demo →  https://huggingface.co/spaces/Sam20202/GLMOCR_Text_extraction](https://huggingface.co/spaces/Sam20202/GLMOCR_Text_extraction)

---

## What is GOT-OCR 2.0?

GOT-OCR 2.0 is a state-of-the-art open-source OCR model from the paper  
**"General OCR Theory: Towards OCR-2.0 via a Unified End-to-end Model"** (arXiv:2409.01704).

Unlike traditional OCR (Tesseract, etc.) it uses a **vision encoder + language model** architecture:

```
Image → [CLIP-style Vision Encoder] → [Qwen2 LM Backbone] → Text
```

It handles:
- Plain text from documents, screenshots, photos
- **Tables** (preserved structure)
- **Mathematical equations** (LaTeX output)
- **Code blocks** (syntax preserved)
- **Multilingual** text
- **Handwriting**

---

## Project Structure

```
got-ocr-project/
├── backend/
│   ├── main.py          # FastAPI server — routes, CORS, request handling
│   ├── ocr_engine.py    # Model loading, inference, OcrResult dataclass
│   └── requirements.txt
├── frontend/
│   └── index.html       # Single-file frontend (served by FastAPI)
├── Dockerfile           # CUDA + CPU build
├── docker-compose.yml   # One-command deployment
└── README.md
```

---

## Quickstart

### Option 1 — Docker (recommended)

```bash
git clone https://github.com/YOUR_USERNAME/got-ocr-project
cd got-ocr-project

# CPU-only (comment out the `deploy` block in docker-compose.yml first)
docker compose up --build

# With GPU
docker compose up --build

# App is live at http://localhost:8000
```

The first build downloads ~2GB of model weights — cached in a Docker volume afterward.

---

### Option 2 — Local Python (no Docker)

```bash
# 1. Clone
git clone https://github.com/YOUR_USERNAME/got-ocr-project
cd got-ocr-project

# 2. Create virtualenv
python -m venv .venv
source .venv/bin/activate          # Windows: .venv\Scripts\activate

# 3. Install dependencies
pip install -r backend/requirements.txt

# 4. Run
cd backend
python main.py

# App is live at http://localhost:8000
```

Model weights (~2 GB) download automatically from HuggingFace on first startup.

---

## API Reference

### `POST /ocr`

Run OCR on an uploaded image.

**Request** — `multipart/form-data`

| Field  | Type   | Required | Description |
|--------|--------|----------|-------------|
| `file` | file   | ✅       | Image file (PNG, JPG, WEBP, GIF, BMP, TIFF, max 20 MB) |
| `mode` | string | ✗        | `ocr` (default) for plain text · `format` for structured (Markdown/LaTeX) |

**Response** — `application/json`

```json
{
  "success":    true,
  "text":       "Extracted text here...",
  "word_count": 142,
  "char_count": 863,
  "latency_ms": 1240.5,
  "mode":       "ocr",
  "model_id":   "stepfun-ai/GOT-OCR2_0",
  "device":     "cuda"
}
```

**Example — curl**
```bash
curl -X POST http://localhost:8000/ocr \
  -F "file=@document.png" \
  -F "mode=ocr"
```

**Example — Python**
```python
import requests

with open("document.png", "rb") as f:
    r = requests.post(
        "http://localhost:8000/ocr",
        files={"file": ("document.png", f, "image/png")},
        data={"mode": "ocr"},
    )

data = r.json()
print(data["text"])
```

**Example — JavaScript fetch**
```js
const formData = new FormData();
formData.append("file", imageFile);
formData.append("mode", "ocr");

const res  = await fetch("http://localhost:8000/ocr", { method: "POST", body: formData });
const data = await res.json();
console.log(data.text);
```

---

### `GET /health`

```json
{
  "status": "ok",
  "model": {
    "model_id": "stepfun-ai/GOT-OCR2_0",
    "device": "cuda",
    "loaded": true,
    "gpu_name": "NVIDIA RTX 3090",
    "gpu_memory_gb": 24.0
  }
}
```

### `GET /metrics`

Session-level stats (resets on server restart).

```json
{
  "total_requests": 14,
  "total_words_extracted": 3821,
  "avg_latency_ms": 980.4,
  "error_count": 0,
  "uptime_seconds": 3620.1
}
```

---

## Hardware Requirements

| Setup | VRAM / RAM | Latency |
|-------|------------|---------|
| NVIDIA GPU (8 GB+ VRAM) | ~4 GB VRAM | ~0.5 – 1.5 s/image |
| CPU (16 GB RAM) | ~3 GB RAM | ~8 – 20 s/image |
| Apple Silicon (MPS) | ~4 GB | ~3 – 6 s/image |

---

## Deployment to Cloud

### Fly.io (GPU, pay-as-you-go)

```bash
fly launch --name got-ocr
fly scale vm a100-40gb
fly deploy
```

### Render / Railway (CPU only)

Push to GitHub → connect repo → set start command:
```
cd backend && uvicorn main:app --host 0.0.0.0 --port $PORT
```

### Vast.ai / RunPod (cheapest GPU)

Rent an RTX 3090 node, SSH in, clone repo, run `docker compose up`.

---

## Architecture Diagram

```
Browser
  │
  │  POST /ocr (multipart image + mode)
  ▼
┌─────────────────────────────────────┐
│  FastAPI  (main.py)                 │
│  ─ CORS middleware                  │
│  ─ file validation (type, size)     │
│  ─ session metrics                  │
└──────────────┬──────────────────────┘
               │  image_bytes, mode
               ▼
┌─────────────────────────────────────┐
│  GotOcrEngine  (ocr_engine.py)      │
│  ─ PIL validation & RGB conversion  │
│  ─ writes temp PNG to disk          │
│  ─ model.chat(tokenizer, path, …)   │
│  ─ returns OcrResult dataclass      │
└──────────────┬──────────────────────┘
               │  (torch.inference_mode)
               ▼
┌─────────────────────────────────────┐
│  GOT-OCR 2.0 Model                  │
│  stepfun-ai/GOT-OCR2_0             │
│  ─ Vision encoder (SigLIP)         │
│  ─ LM backbone (Qwen2-0.5B)        │
│  ─ Runs on CUDA / CPU / MPS        │
└─────────────────────────────────────┘
```

---

## What makes this a good portfolio project?

- **Self-hosted ML inference** — no API dependency, model runs on your server
- **End-to-end system** — frontend + REST API + ML pipeline + Docker
- **Production patterns** — lifespan events, CORS, input validation, error handling, metrics endpoint, health check
- **Real ML engineering** — model loading, device management, temp file handling, `torch.inference_mode()`
- **Clean code** — dataclasses, logging, type hints, docstrings

---

## References

- Paper: [GOT-OCR 2.0](https://arxiv.org/abs/2409.01704)
- Model: [stepfun-ai/GOT-OCR2_0](https://huggingface.co/stepfun-ai/GOT-OCR2_0)
- Code: [GOT-OCR2.0 GitHub](https://github.com/Ucas-HaoranWei/GOT-OCR2.0)
