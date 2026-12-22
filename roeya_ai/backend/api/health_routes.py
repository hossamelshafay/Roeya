"""Health check and static frontend index routes."""

from __future__ import annotations

import os
from flask import Blueprint, current_app, jsonify, request

health_bp = Blueprint("health", __name__)


@health_bp.get("/")
def serve_index():
    static_folder = current_app.static_folder
    if static_folder and os.path.exists(os.path.join(static_folder, "index.html")):
        return current_app.send_static_file("index.html")
    return jsonify({"status": "ok", "message": "ROEYA API is running"})


@health_bp.get("/api/health")
def health():
    return jsonify({"status": "ok"})


@health_bp.get("/api/readiness")
def readiness():
    """Local diagnostics only; never calls providers or declares file presence inference."""
    if (os.getenv("ROEYA_ENABLE_LOCAL_READINESS") != "1"
            or request.remote_addr not in {"127.0.0.1", "::1"}):
        return jsonify({"error_code": "NOT_FOUND"}), 404
    from pathlib import Path
    import importlib.util
    from backend.core.config import ROOT_DIR, get_gemini_api_key, get_cloudflare_raw_config, is_placeholder
    from backend.features.style_analysis import analysis_status
    from backend.features.furniture.visual_bundle import visual_status
    root = Path(ROOT_DIR)
    catalog = all((root / p).is_file() for p in (
        "data/processed/furniture_catalog.parquet", "data/cleaned/ikea_us_cleaned.parquet"))
    model = (root / "models/furniture_price_prediction_ui/best_model.joblib").is_file()
    dependencies = all(importlib.util.find_spec(x) is not None for x in ("pandas", "pyarrow", "catboost", "sklearn"))
    account, token, _ = get_cloudflare_raw_config()
    return jsonify({"status": "partial", "providers_called": False,
        "check_scope": "Local resource inventory; inference is not performed by this check.", "features": {
        "catalog": {"resources_present": catalog, "dependencies_discoverable": dependencies, "runtime_verified": False},
        "price_prediction": {"resources_present": catalog and model, "dependencies_discoverable": dependencies, "inference_verified": False},
        "product_details": {"resources_present": catalog and (root / "data/products-us.jsonl").is_file()},
        "visual_search": visual_status(),
        "style_classifier": analysis_status(),
        "design_generation": {"gemini_configured": not is_placeholder(get_gemini_api_key()),
            "cloudflare_configured": not is_placeholder(account) and not is_placeholder(token), "inference_verified": False},
        "authentication": {"runtime_present": importlib.util.find_spec("firebase_admin") is not None,
                           "verification_required": True},
    }})
