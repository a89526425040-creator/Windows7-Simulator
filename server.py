import json
import os
import time
import urllib.error
import urllib.request
from collections import defaultdict, deque

from fastapi import FastAPI, HTTPException, Request
from fastapi.middleware.cors import CORSMiddleware

app = FastAPI(title="Windows 7 Simulator AI", version="1.0.0")
app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_credentials=False,
    allow_methods=["GET", "POST", "OPTIONS"],
    allow_headers=["Content-Type"],
)

# Simple per-IP protection against accidental request loops and basic abuse.
_requests = defaultdict(deque)
RATE_LIMIT = 12
RATE_WINDOW_SECONDS = 60
MAX_MESSAGE_CHARS = 1800
MAX_HISTORY_MESSAGES = 10


@app.get("/health")
async def health():
    return {
        "ok": True,
        "service": "Windows 7 Simulator AI",
        "gemini_configured": bool(os.getenv("GEMINI_API_KEY")),
    }


def _rate_limit(client_ip: str) -> None:
    now = time.time()
    bucket = _requests[client_ip]
    while bucket and now - bucket[0] > RATE_WINDOW_SECONDS:
        bucket.popleft()
    if len(bucket) >= RATE_LIMIT:
        raise HTTPException(status_code=429, detail="Too many requests. Please wait a minute.")
    bucket.append(now)


def _build_prompt(message: str, history: list, language: str) -> str:
    language_name = "Russian" if language == "ru" else "English"
    transcript = []
    for item in history[-MAX_HISTORY_MESSAGES:]:
        if not isinstance(item, dict):
            continue
        role = str(item.get("role", ""))
        content = str(item.get("content", "")).strip()
        if role not in ("user", "assistant") or not content:
            continue
        content = content[:MAX_MESSAGE_CHARS]
        transcript.append(("User" if role == "user" else "Assistant") + ": " + content)

    context = "\n".join(transcript)
    return (
        "You are the helpful AI assistant built into a Windows 7 desktop simulator. "
        "Answer naturally, accurately, and in useful detail. Explain difficult ideas "
        "step by step, use examples when helpful, and format answers with short headings "
        "or lists when appropriate. Do not invent facts or sources. For current, changing, "
        "or factual questions, use Google Search when useful and cite the sources returned "
        "by the search tool. If evidence is uncertain, say so. Never claim to be Google. "
        "Reply in " + language_name + ".\n\n"
        + ("Conversation so far:\n" + context + "\n\n" if context else "")
        + "Current user message:\n" + message
    )


def _extract_response(data: dict):
    answer_parts = []
    sources = []
    for step in data.get("steps", []):
        if step.get("type") != "model_output":
            continue
        for block in step.get("content", []):
            if block.get("type") != "text":
                continue
            text = str(block.get("text", "")).strip()
            if text:
                answer_parts.append(text)
            for annotation in block.get("annotations", []):
                if annotation.get("type") == "url_citation":
                    url = str(annotation.get("url", "")).strip()
                    title = str(annotation.get("title", "")).strip() or url
                    if url.startswith("https://") and all(s["url"] != url for s in sources):
                        sources.append({"title": title, "url": url})
    answer = "\n\n".join(answer_parts).strip()
    if not answer:
        raise HTTPException(status_code=502, detail="Gemini returned an empty answer. Please try again.")
    return answer, sources[:8]


@app.post("/chat")
async def chat(payload: dict, request: Request):
    client_ip = request.client.host if request.client else "unknown"
    _rate_limit(client_ip)

    api_key = os.getenv("GEMINI_API_KEY", "").strip()
    if not api_key:
        raise HTTPException(status_code=503, detail="The AI service is not configured yet. Add GEMINI_API_KEY on the hosting service.")

    message = str(payload.get("message", "")).strip()
    if not message:
        raise HTTPException(status_code=400, detail="Please enter a question.")
    if len(message) > MAX_MESSAGE_CHARS:
        raise HTTPException(status_code=413, detail=f"Please keep messages under {MAX_MESSAGE_CHARS} characters.")

    language = "ru" if payload.get("language", "ru") == "ru" else "en"
    history = payload.get("history", [])
    if not isinstance(history, list):
        history = []

    model = os.getenv("GEMINI_MODEL", "gemini-3.8-flash").strip()
    body = {
        "model": model,
        "input": _build_prompt(message, history, language),
        "tools": [{"type": "google_search"}],
        "store": False,
    }
    api_request = urllib.request.Request(
        "https://generativelanguage.googleapis.com/v1beta/interactions",
        data=json.dumps(body).encode("utf-8"),
        headers={
            "Content-Type": "application/json",
            "x-goog-api-key": api_key,
        },
        method="POST",
    )

    try:
        with urllib.request.urlopen(api_request, timeout=90) as response:
            result = json.loads(response.read().decode("utf-8"))
    except urllib.error.HTTPError as error:
        details = error.read().decode("utf-8", errors="replace")[:1200]
        raise HTTPException(status_code=502, detail=f"Gemini API error ({error.code}): {details}")
    except (urllib.error.URLError, TimeoutError):
        raise HTTPException(status_code=504, detail="Gemini did not respond in time. Please try again.")
    except json.JSONDecodeError:
        raise HTTPException(status_code=502, detail="Gemini returned invalid data.")

    answer, sources = _extract_response(result)
    return {"ok": True, "answer": answer, "sources": sources, "model": model}
