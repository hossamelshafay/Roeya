"""Safe, actionable resource errors shared by API adapters and services."""
from pathlib import Path

from backend.core.config import ROOT_DIR


class ResourceUnavailable(RuntimeError):
    def __init__(self, code: str, resources: list[str]):
        super().__init__("Required server resources are unavailable.")
        self.code = code
        self.resources = resources


def require_files(*paths: str | Path) -> None:
    missing = []
    root = Path(ROOT_DIR)
    for value in paths:
        path = Path(value)
        if not path.is_file():
            try:
                missing.append(path.relative_to(root).as_posix())
            except ValueError:
                missing.append(path.name)
    if missing:
        raise ResourceUnavailable("RESOURCE_MISSING", missing)


def unavailable_response(error: ResourceUnavailable):
    from flask import jsonify
    return jsonify({"error": str(error), "error_code": error.code,
                    "missing_resources": error.resources}), 503


def require_furniture_data():
    require_files(Path(ROOT_DIR) / "data/processed/furniture_catalog.parquet",
                  Path(ROOT_DIR) / "data/cleaned/ikea_us_cleaned.parquet")
