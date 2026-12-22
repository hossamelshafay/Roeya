"""Validate API specifications before resource loading or pandas preprocessing."""
import math
from backend.features.furniture.taxonomy import UI_CATEGORY_NAMES

TEXT_FIELDS = ("subcategory", "furniture_type", "material", "secondary_material",
    "upholstery_material", "finish_type", "color", "product_range", "bed_size",
    "mattress_firmness", "configuration")
COUNTS = ("n_seats", "n_pieces", "n_doors", "n_drawers", "n_shelves")


def number(value, name: str, *, integer=False, positive=False):
    if isinstance(value, bool) or not isinstance(value, (str, int, float)):
        raise ValueError(f"'{name}' must be a finite number.")
    try:
        result = float(value)
    except (ValueError, TypeError, OverflowError) as exc:
        raise ValueError(f"'{name}' must be a finite number.") from exc
    if not math.isfinite(result) or result < 0 or (positive and result == 0):
        raise ValueError(f"'{name}' is outside the valid numeric range.")
    if integer and not result.is_integer():
        raise ValueError(f"'{name}' must be an integer.")
    return int(result) if integer else result


def validate_specs(payload):
    if not isinstance(payload, dict):
        raise ValueError("Request body must be a JSON object.")
    category = payload.get("category")
    if not isinstance(category, str) or category not in UI_CATEGORY_NAMES:
        raise ValueError("Invalid or missing 'category'.")
    for key in TEXT_FIELDS:
        if payload.get(key) is not None and not isinstance(payload[key], str):
            raise ValueError(f"'{key}' must be text.")
    for key in ("has_storage", "is_combo"):
        if key in payload and not isinstance(payload[key], bool):
            raise ValueError(f"'{key}' must be a boolean.")
    dimensions = []
    for key in ("width", "depth", "height"):
        if payload.get(key) not in (None, ""):
            dimensions.append(number(payload[key], key, positive=True))
    if dimensions and not math.isfinite(math.prod(dimensions)):
        raise ValueError("Combined dimensions exceed the supported numeric range.")
    for key in COUNTS:
        if payload.get(key) not in (None, ""):
            number(payload[key], key, integer=True)


def validate_recommendation(payload, limit=4, offset=0, sort_by="match"):
    validate_specs(payload)
    limit = max(1, min(number(limit, "limit", integer=True), 100))
    offset = number(offset, "offset", integer=True)
    if not isinstance(sort_by, str) or sort_by.strip().lower() not in {
        "match", "price_asc", "price_desc", "closest_price"}:
        raise ValueError("Invalid recommendation sort order.")
    price = payload.get("predicted_price_egp")
    if price not in (None, ""):
        number(price, "predicted_price_egp")
    return limit, offset, sort_by.strip().lower()
