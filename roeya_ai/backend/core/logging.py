"""Centralized logging configuration for ROEYA backend."""

from __future__ import annotations

import logging
import os


class SecretFilter(logging.Filter):
    def filter(self, record):
        message = record.getMessage()
        for name in ("GEMINI_API_KEY", "CLOUDFLARE_API_TOKEN", "CLOUDFLARE_ACCOUNT_ID"):
            value = os.getenv(name, "").strip().strip("\"'")
            if value:
                message = message.replace(value, "[REDACTED]")
        record.msg, record.args = message, ()
        # Upstream exceptions may embed authorization URLs or request bodies.
        record.exc_info = None
        record.exc_text = None
        return True


def configure_logging() -> None:
    """Configure root logger level and format if not already configured."""
    level_name = os.getenv("LOG_LEVEL", "INFO").upper()
    level = getattr(logging, level_name, logging.INFO)
    logging.basicConfig(
        level=level,
        format="%(asctime)s [%(levelname)s] %(name)s: %(message)s",
    )
    for handler in logging.getLogger().handlers:
        if not any(isinstance(item, SecretFilter) for item in handler.filters):
            handler.addFilter(SecretFilter())
    for name in ("httpx", "httpcore", "google_genai"):
        logging.getLogger(name).setLevel(logging.WARNING)
