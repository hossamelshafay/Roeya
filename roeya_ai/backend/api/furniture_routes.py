"""Flask Blueprint for Furniture Price Prediction, Recommendation & Local Image Serving."""

from __future__ import annotations

from flask import Blueprint, abort, jsonify, request, send_file

from backend.core.resources import ResourceUnavailable, require_furniture_data, unavailable_response
from backend.features.furniture.taxonomy import UI_CATEGORY_NAMES
from backend.features.furniture.input_validation import validate_specs, validate_recommendation
from backend.features.furniture.product_images import find_product_image
from backend.features.furniture.translations import (
    translate_category,
    translate_filters_payload,
    translate_recommendations_payload,
)

furniture_bp = Blueprint("furniture", __name__, url_prefix="/furniture")


@furniture_bp.get("/products/<identifier>")
def furniture_product_detail(identifier):
    try:
        from backend.features.furniture.product_details_service import get_product_details
        return jsonify(get_product_details(identifier))
    except KeyError:
        return jsonify({"error": "Product not found.", "error_code": "PRODUCT_NOT_FOUND"}), 404
    except ValueError:
        return jsonify({"error": "Invalid product identifier.", "error_code": "INVALID_PRODUCT"}), 400
    except ResourceUnavailable as exc:
        return unavailable_response(exc)
    except ImportError:
        return unavailable_response(ResourceUnavailable("DEPENDENCY_UNAVAILABLE", ["backend/requirements.txt"]))
    except Exception:
        return jsonify({"error": "Product details could not be loaded.", "error_code": "PRODUCT_DETAILS_FAILED"}), 500

@furniture_bp.get("/categories")
def furniture_categories():
    """Return the 12 furniture & decor categories with product counts."""
    try:
        require_furniture_data()
        from backend.features.furniture.catalog_service import get_categories
        cats = [
            {**c, "name_ar": translate_category(c["id"], c["name"])}
            for c in get_categories()
        ]
        return jsonify({"categories": cats}), 200
    except ResourceUnavailable as exc:
        return unavailable_response(exc)
    except ImportError:
        return unavailable_response(ResourceUnavailable("DEPENDENCY_UNAVAILABLE", ["backend/requirements.txt"]))
    except Exception:
        return jsonify({"error": "Failed to load categories."}), 500


@furniture_bp.get("/filters")
def furniture_filters():
    """Return dynamic filters for a selected category, optional subcategory & furniture_type."""
    category_id = request.args.get("category", "").strip()
    subcategory = request.args.get("subcategory", "").strip() or None
    furniture_type = request.args.get("furniture_type", "").strip() or None
    if not category_id:
        return jsonify({"error": "Query parameter 'category' is required."}), 400

    try:
        if category_id not in UI_CATEGORY_NAMES:
            raise ValueError("Unknown furniture category.")
        require_furniture_data()
        from backend.features.furniture.catalog_service import get_filters
        data = get_filters(category_id, subcategory, furniture_type)
        return jsonify(translate_filters_payload(data)), 200
    except ResourceUnavailable as exc:
        return unavailable_response(exc)
    except ImportError:
        return unavailable_response(ResourceUnavailable("DEPENDENCY_UNAVAILABLE", ["backend/requirements.txt"]))
    except ValueError as val_exc:
        return jsonify({"error": str(val_exc)}), 400
    except Exception:
        return jsonify({"error": "Failed to load filters."}), 500


@furniture_bp.post("/predict")
def furniture_predict():
    """Predict furniture price in EGP from UI specifications."""
    if not request.is_json:
        return jsonify({"error": "Request body must be JSON."}), 400

    payload = request.get_json(silent=True)
    if not isinstance(payload, dict):
        return jsonify({"error": "Request body must be a JSON object."}), 400
    try:
        validate_specs(payload)
        require_furniture_data()
        from backend.features.furniture.prediction_service import predict_furniture_price
        result = predict_furniture_price(payload)
        return jsonify(result), 200
    except ResourceUnavailable as exc:
        return unavailable_response(exc)
    except ImportError:
        return unavailable_response(ResourceUnavailable("DEPENDENCY_UNAVAILABLE", ["backend/requirements.txt"]))
    except ValueError as val_exc:
        return jsonify({"error": str(val_exc)}), 400
    except Exception:
        return jsonify({"error": "Prediction failed."}), 500


@furniture_bp.post("/recommend")
def furniture_recommend():
    """Return top furniture recommendations."""
    if not request.is_json:
        return jsonify({"error": "Request body must be JSON."}), 400

    payload = request.get_json(silent=True)
    if not isinstance(payload, dict):
        return jsonify({"error": "Request body must be a JSON object."}), 400
    try:
        validate_recommendation(payload, payload.get("limit", 4), payload.get("offset", 0),
                                payload.get("sort_by", "match"))
        require_furniture_data()
        from backend.features.furniture.recommendation_service import recommend_furniture
        result = recommend_furniture(
            payload,
            limit=payload.get("limit", 4),
            offset=payload.get("offset", 0),
            sort_by=payload.get("sort_by", "match"),
        )
        return jsonify(translate_recommendations_payload(result)), 200
    except ResourceUnavailable as exc:
        return unavailable_response(exc)
    except ImportError:
        return unavailable_response(ResourceUnavailable("DEPENDENCY_UNAVAILABLE", ["backend/requirements.txt"]))
    except ValueError as val_exc:
        return jsonify({"error": str(val_exc)}), 400
    except Exception:
        return jsonify({"error": "Recommendation failed."}), 500


@furniture_bp.get("/images/<path:filename>")
def furniture_image(filename: str):
    """Serve local IKEA product images safely (restricted to images-us/*.jpg)."""
    image = find_product_image(filename)
    if image is None:
        abort(404)
    return send_file(image, max_age=86400)
