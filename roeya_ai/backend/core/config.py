"""Centralized environment and path configuration for ROEYA backend."""

from __future__ import annotations

import os
from dotenv import load_dotenv

BACKEND_DIR = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
ROOT_DIR = os.path.dirname(BACKEND_DIR)
FRONTEND_DIR = os.path.join(ROOT_DIR, "frontend")

DATA_IKEA_DIR = os.path.join(ROOT_DIR, "data")
MODELS_DIR = os.path.join(ROOT_DIR, "models")

# The original 2.5 Flash alias is listed in metadata but rejects operations for
# new projects. Google recommends this multimodal replacement (see acceptance
# root-cause evidence). Existing model environment overrides remain authoritative.
DEFAULT_GEMINI_TEXT_MODEL = "gemini-3.5-flash-lite"
DEFAULT_GEMINI_VISION_MODEL = "gemini-3.5-flash-lite"
DEFAULT_CLOUDFLARE_IMAGE_MODEL = "@cf/black-forest-labs/flux-2-klein-9b"

_PLACEHOLDER_PREFIXES = ("YOUR_", "PLACEHOLDER", "<", "TODO", "CHANGE_ME")


def load_env() -> None:
    """Load root .env first, then override with backend/.env."""
    root_env = os.path.join(ROOT_DIR, ".env")
    backend_env = os.path.join(BACKEND_DIR, ".env")
    if os.path.exists(root_env):
        load_dotenv(root_env, override=False)
    if os.path.exists(backend_env):
        load_dotenv(backend_env, override=True)
    load_dotenv(override=False)


def is_placeholder(value: str) -> bool:
    """Return True if value is empty or looks like an unfilled template placeholder."""
    v = (value or "").strip().strip("\"'").strip()
    return not v or any(v.upper().startswith(p) for p in _PLACEHOLDER_PREFIXES)


def get_gemini_api_key() -> str:
    load_env()
    return (os.getenv("GEMINI_API_KEY") or "").strip()


def get_gemini_text_model() -> str:
    load_env()
    return (os.getenv("GEMINI_TEXT_MODEL") or DEFAULT_GEMINI_TEXT_MODEL).strip()


def get_gemini_vision_model() -> str:
    load_env()
    return (os.getenv("GEMINI_VISION_MODEL") or DEFAULT_GEMINI_VISION_MODEL).strip()


def get_gemini_style_api_version() -> str:
    """Keep structured vision calls on the original Gemini Developer API.

    New SDKs may default to v1; explicitly preserve v1beta for this feature while
    respecting the SDK's standard operator override. Other provider calls retain
    their existing behavior.
    """
    value = (os.getenv("GOOGLE_GENAI_API_VERSION") or "v1beta").strip()
    return "v1beta" if value == "beta" else value


def get_cloudflare_raw_config() -> tuple[str, str, str]:
    """Return normalized (account_id, api_token, model) from environment."""
    load_env()
    account_id = os.getenv("CLOUDFLARE_ACCOUNT_ID", "").strip().strip("\"'").strip()
    api_token = os.getenv("CLOUDFLARE_API_TOKEN", "").strip().strip("\"'").strip()
    if api_token.startswith("Bearer "):
        api_token = api_token[7:].strip()
    model = (
        os.getenv("CLOUDFLARE_IMAGE_MODEL", DEFAULT_CLOUDFLARE_IMAGE_MODEL)
        .strip()
        .strip("\"'")
        .strip()
        or DEFAULT_CLOUDFLARE_IMAGE_MODEL
    )
    return account_id, api_token, model


# Load environment at import time so module-level readers see configured values.
load_env()
