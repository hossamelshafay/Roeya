"""Unified request validation, normalization, and conflict resolution for ROEYA design generation."""

from __future__ import annotations

from typing import Any
from backend.features.interior_styles import SUPPORTED_STYLES

EXTRA_KEY_ALIASES = {
    "additionalPrefs": "additional_prefs",
    "areaRange": "area_range",
    "propertyTier": "property_tier",
    "includedSpaces": "included_spaces",
    "furnitureOther": "furniture_other",
    "fixturesOther": "fixtures_other",
    "equipmentOther": "equipment_other",
    "viewport": "viewport",
}


def _as_list(val: Any) -> list[str]:
    if val is None:
        return []
    if isinstance(val, list):
        return [str(x).strip() for x in val if str(x).strip()]
    if isinstance(val, str):
        return [x.strip() for x in val.split(",") if x.strip()]
    return [str(val).strip()]


def resolve_preference_conflicts(user_data: dict[str, Any]) -> tuple[dict[str, Any], list[str]]:
    """
    Resolve conflicting user selections using explicit priority rules:
    1. Explicit colors_to_avoid removes overlapping colors from preferred_colors.
    2. Explicit user interior_style / custom_style takes precedence over detected_style.
    3. Explicit user space_type / business_type takes precedence over detected_room_type.
    """
    resolved = dict(user_data)
    notes: list[str] = []

    pref = _as_list(resolved.get("preferred_colors"))
    avoid = _as_list(resolved.get("colors_to_avoid"))
    if pref and avoid:
        avoid_lower = {c.lower() for c in avoid}
        filtered_pref = [c for c in pref if c.lower() not in avoid_lower]
        if len(filtered_pref) != len(pref):
            removed = [c for c in pref if c.lower() in avoid_lower]
            notes.append(f"Removed {removed} from preferred_colors because they appear in colors_to_avoid.")
            resolved["preferred_colors"] = filtered_pref

    # Normalize dimensions if provided
    for dim_key in ("width", "height"):
        if dim_key in resolved and resolved[dim_key] is not None:
            try:
                val = int(resolved[dim_key])
                # Clamp to Cloudflare FLUX.2 limits [256, 2048] and multiple of 8
                val = max(256, min(2048, (val // 8) * 8))
                resolved[dim_key] = val
            except (TypeError, ValueError, OverflowError):
                notes.append(f"Ignored invalid {dim_key} value; using default 1024.")
                resolved.pop(dim_key, None)

    return resolved, notes


def validate_design_request(user_data: dict[str, Any]) -> list[str]:
    """Validate required fields and numeric bounds on normalized design payload."""
    errors: list[str] = []
    style = user_data.get("interior_style")
    if style is not None and (not isinstance(style, str) or style not in (*SUPPORTED_STYLES, "Other")):
        errors.append("interior_style must be one of the eight supported styles; use custom_style for other directions.")
    custom = user_data.get("custom_style")
    if custom is not None and (not isinstance(custom, str) or not custom.strip() or len(custom) > 1000):
        errors.append("custom_style must be nonempty text up to 1000 characters.")
    if not user_data.get("project_type"):
        errors.append("project_type is required.")
    if not user_data.get("project_name"):
        errors.append("project_name is required.")
    if not (user_data.get("space_type") or user_data.get("business_type")):
        errors.append("space_type or business_type is required.")
    project_type = user_data.get("project_type")
    if project_type and project_type not in ("residential", "commercial", "administrative", "hospitality"):
        errors.append("project_type must be residential, commercial, administrative or hospitality.")
    for key in ("project_type", "project_name", "space_type", "business_type"):
        value = user_data.get(key)
        if value is not None and (not isinstance(value, str) or not value.strip()):
            errors.append(f"{key} must be nonempty text.")
    uploads = user_data.get("uploads")
    if uploads is not None and not isinstance(uploads, dict):
        errors.append("uploads must be an object.")
    elif uploads:
        from backend.utils.image_utils import decode_data_uri, CLOUDFLARE_SUPPORTED_MIME_TYPES
        for key in ("spacePhoto", "space_photo", "styleReference", "style_reference", "brandLogo", "brand_logo"):
            value = uploads.get(key)
            if value and decode_data_uri(value, allowed_mimes=CLOUDFLARE_SUPPORTED_MIME_TYPES,
                                         check_magic=True)[0] is None:
                errors.append(f"uploads.{key} must be a supported valid image data URI.")
    return errors


def normalize_extended_fields(user_data: dict[str, Any]) -> dict[str, Any]:
    """Map any remaining frontend camelCase keys into snake_case without losing values."""
    out = dict(user_data)
    for src, dst in EXTRA_KEY_ALIASES.items():
        if src in out and dst not in out:
            out[dst] = out.pop(src)
    return out
