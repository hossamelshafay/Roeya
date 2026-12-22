"""Google Gemini AI provider wrapper (text JSON generation & vision analysis)."""

from __future__ import annotations

import logging
import os
from typing import TYPE_CHECKING

if TYPE_CHECKING:
    from google import genai

from backend.core.config import (
    get_gemini_api_key,
    get_gemini_text_model,
    get_gemini_vision_model,
    get_gemini_style_api_version,
    is_placeholder,
)

logger = logging.getLogger(__name__)


def create_gemini_client(timeout_ms: int | None = None) -> genai.Client:
    """Create a configured google-genai Client using GEMINI_API_KEY."""
    api_key = get_gemini_api_key()
    if is_placeholder(api_key):
        raise RuntimeError("GEMINI_API_KEY is not configured.")
    from google import genai
    from google.genai import types
    if os.getenv("ROEYA_SINGLE_ATTEMPT") == "1":
        return genai.Client(api_key=api_key, http_options=types.HttpOptions(
            timeout=90_000, retry_options=types.HttpRetryOptions(attempts=1)))
    if timeout_ms is not None:
        return genai.Client(api_key=api_key, http_options=types.HttpOptions(timeout=timeout_ms))
    return genai.Client(api_key=api_key)


def generate_json_content(client: genai.Client, prompt: str, temperature: float = 0.7):
    """Call Gemini text model requesting JSON output."""
    from google.genai import types
    model_name = get_gemini_text_model()
    logger.info("Using Gemini text model: %s", model_name)
    return client.models.generate_content(
        model=model_name,
        contents=prompt,
        config=types.GenerateContentConfig(
            temperature=temperature,
            response_mime_type="application/json",
        ),
    )


def call_vision_model(
    client: genai.Client,
    image_bytes: bytes,
    mime_type: str,
    prompt: str,
    timeout_sec: int = 60,
) -> str:
    """Send one image + prompt to Gemini Vision and return response text (or '')."""
    try:
        from google.genai import types
        model_name = get_gemini_vision_model()
        response = client.models.generate_content(
            model=model_name,
            contents=[
                types.Part.from_bytes(data=image_bytes, mime_type=mime_type),
                prompt,
            ],
            config=types.GenerateContentConfig(
                http_options=types.HttpOptions(timeout=timeout_sec * 1000),
            ),
        )
        return (response.text or "").strip()
    except Exception:
        logger.warning("Gemini Vision call failed.")
        return ""


def generate_vision_json_content(client, image_bytes: bytes, mime_type: str, prompt: str, schema: dict):
    """Structured multimodal analysis; errors propagate to the feature adapter.

    One bounded attempt avoids silent retries of a potentially billable request.
    Existing design-generation provider behavior remains unchanged.
    """
    from google.genai import types
    return client.models.generate_content(
        model=get_gemini_vision_model(),
        contents=[types.Part.from_bytes(data=image_bytes, mime_type=mime_type), prompt],
        config=types.GenerateContentConfig(
            temperature=0,
            max_output_tokens=2048,
            response_mime_type="application/json",
            response_json_schema=schema,
            http_options=types.HttpOptions(timeout=60_000, api_version=get_gemini_style_api_version(),
                retry_options=types.HttpRetryOptions(attempts=1)),
        ),
    )
