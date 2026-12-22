"""Existing authenticated endpoint backed by structured Gemini image analysis."""
from flask import Blueprint, jsonify, request
from backend.features.style_analysis import analyze_style, analysis_status, StyleAnalysisError
from backend.utils.image_utils import decode_data_uri

classification_bp = Blueprint("classification", __name__)


@classification_bp.get("/api/classify-style/status")
def classification_status():
    return jsonify(analysis_status())


@classification_bp.post("/api/classify-style")
def classify_style():
    if request.content_length and request.content_length > 15 * 1024 * 1024:
        return jsonify({"error_code": "INVALID_IMAGE"}), 413
    payload = request.get_json(silent=True)
    if not isinstance(payload, dict) or not isinstance(payload.get("image"), str):
        return jsonify({"error_code": "INVALID_IMAGE"}), 400
    if len(payload["image"]) > 14 * 1024 * 1024:
        return jsonify({"error_code": "INVALID_IMAGE"}), 413
    raw, _ = decode_data_uri(payload["image"], allowed_mimes={"image/jpeg", "image/png", "image/webp"}, check_magic=True)
    if raw is None:
        return jsonify({"error_code": "INVALID_IMAGE"}), 400
    try:
        return jsonify(analyze_style(raw))
    except StyleAnalysisError as exc:
        response = jsonify({"error_code": exc.code})
        if exc.status == 429:
            response.headers["Retry-After"] = "60"
        return response, exc.status
