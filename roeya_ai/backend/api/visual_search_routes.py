"""Validated photo upload contract for the recovered trained search service."""
from flask import Blueprint, jsonify, request
from backend.core.resources import ResourceUnavailable, unavailable_response
from backend.features.furniture.visual_bundle import require_visual_bundle, visual_status, validate_visual_metadata
from backend.utils.image_utils import decode_data_uri, MAX_IMAGE_BYTES, CLOUDFLARE_SUPPORTED_MIME_TYPES

visual_search_bp = Blueprint("visual_search", __name__, url_prefix="/furniture")


@visual_search_bp.get("/visual-search/status")
def status():
    return jsonify(visual_status())


@visual_search_bp.post("/visual-search")
def search():
    if request.is_json:
        payload = request.get_json(silent=True)
        if not isinstance(payload, dict):
            return {"error_code": "INVALID_REQUEST"}, 400
        raw = payload.get("image_data_uri", payload.get("image"))
        if not isinstance(raw, str) or len(raw) > 14 * 1024 * 1024:
            return {"error_code": "INVALID_IMAGE"}, 400
        image, _ = decode_data_uri(raw, allowed_mimes=CLOUDFLARE_SUPPORTED_MIME_TYPES, check_magic=True)
    elif "image" in request.files:
        payload = request.form.to_dict()
        uploaded = request.files["image"]
        if uploaded.mimetype not in CLOUDFLARE_SUPPORTED_MIME_TYPES:
            return {"error_code": "INVALID_IMAGE"}, 400
        image = uploaded.read(MAX_IMAGE_BYTES + 1)
    else:
        return {"error_code": "INVALID_REQUEST"}, 400
    if not image or len(image) > MAX_IMAGE_BYTES:
        return {"error_code": "INVALID_IMAGE"}, 400
    try:
        limit, offset = payload.get("limit", 6), payload.get("offset", 0)
        if request.files:
            limit, offset = int(limit), int(offset)
        if type(limit) is not int or type(offset) is not int or not 1 <= limit <= 50 or not 0 <= offset <= 100000:
            raise ValueError()
        selected = payload.get("selected_class")
        if selected is not None and (not isinstance(selected, str) or len(selected) > 64):
            raise ValueError()
    except (ValueError, TypeError):
        return {"error_code": "INVALID_PAGINATION"}, 400
    try:
        if selected is not None and visual_status()["artifacts_present"]:
            if selected not in validate_visual_metadata()["class_ids"]:
                return {"error_code": "INVALID_IMAGE_OR_CLASS"}, 400
        require_visual_bundle()
        from backend.features.furniture.visual_search_service import search_by_image, NonFurnitureImageError
        from backend.features.furniture.translations import translate_recommendations_payload
        try:
            return jsonify(translate_recommendations_payload(search_by_image(image, limit, offset, selected)))
        except NonFurnitureImageError as exc:
            return {"error": str(exc), "error_ar": exc.message_ar, "is_non_furniture": True,
                    "predicted_class": exc.predicted_class, "top_predictions": exc.top_predictions}, 422
    except ResourceUnavailable as exc:
        return unavailable_response(exc)
    except ImportError:
        return unavailable_response(ResourceUnavailable("DEPENDENCY_UNAVAILABLE", ["visual search runtime"]))
    except ValueError:
        return {"error_code": "INVALID_IMAGE_OR_CLASS"}, 400
    except Exception:
        return {"error_code": "VISUAL_INFERENCE_FAILED", "error": "Visual inference is unavailable."}, 503
