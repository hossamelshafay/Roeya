"""Interior design generation API routes."""

from __future__ import annotations

import logging
from flask import Blueprint, jsonify, request

from backend.features.interior_design.service import (
    DesignValidationError,
    generate_interior_design,
)

logger = logging.getLogger(__name__)
design_bp = Blueprint("design", __name__)


@design_bp.post("/api/generate-design")
def generate_design():
    if not request.is_json:
        return jsonify({"error": "Request body must be JSON."}), 400

    payload = request.get_json(silent=True)
    if not isinstance(payload, dict):
        return jsonify({"error": "Request body must be a JSON object."}), 400
    try:
        result = generate_interior_design(payload)
        if not result.get("concept_generation_ok") and not result.get("image_generation_ok"):
            code = result.get("error_type", "GENERATION_FAILED")
            return jsonify({"error": "The design service could not produce a result.",
                            "error_code": code}), 503 if code in {
                                "CF_NOT_CONFIGURED", "CF_AUTH_ERROR", "CF_QUOTA_ERROR"
                            } else 502
        return jsonify(result)
    except DesignValidationError as val_exc:
        return jsonify({"error": str(val_exc), "details": val_exc.details}), 400
    except ImportError:
        return jsonify({"error": "Design runtime dependencies are unavailable.",
                        "error_code": "DEPENDENCY_UNAVAILABLE"}), 503
    except Exception:
        logger.error("Failed to generate design concept")
        return jsonify({
            "error": "Could not generate the design concept right now.",
        }), 502
