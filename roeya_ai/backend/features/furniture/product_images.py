"""Resolve local product images without copying the catalog's image dataset."""

from pathlib import Path
from urllib.parse import quote

from backend.core.config import ROOT_DIR

IMAGE_ROOTS = (Path(ROOT_DIR) / "dataset",)
IMAGE_EXTENSIONS = {".jpg", ".jpeg", ".png", ".webp"}


def find_product_image(relative_path: str) -> Path | None:
    """Find a catalog image in the existing dataset directory."""
    parts = relative_path.replace("\\", "/").lstrip("/").split("/")
    if (
        len(parts) < 2
        or parts[0] != "images-us"
        or any(part in {"", ".", ".."} or ":" in part or "\x00" in part for part in parts)
        or Path(parts[-1]).suffix.lower() not in IMAGE_EXTENSIONS
    ):
        return None

    for directory in IMAGE_ROOTS:
        try:
            image_dir = directory.resolve()
            candidate = image_dir.joinpath(*parts[1:]).resolve()
            if candidate.is_relative_to(image_dir) and candidate.is_file():
                return candidate
        except (OSError, RuntimeError):
            continue
    return None


def product_image_url(relative_path: str) -> str:
    """Return a relative URL only for a locally available product image."""
    relative_path = relative_path.replace("\\", "/").lstrip("/")
    if find_product_image(relative_path) is None:
        return ""
    return f"/furniture/images/{quote(relative_path)}"
