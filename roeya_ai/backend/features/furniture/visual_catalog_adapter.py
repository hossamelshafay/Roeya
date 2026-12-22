"""Small compatibility bridge for the preserved original TFLite search service."""
from backend.features.furniture.catalog_service import load_furniture_catalog as _catalog
from backend.features.furniture.product_images import product_image_url as resolve_image_url


def load_furniture_catalog():
    df = _catalog().copy()
    # No manufactured variant identities: catalog product IDs are stable keys.
    df["product_group_id"] = df["product_id"]
    df["product_base_name"] = df["clean_title"].str.split(",").str[0]
    df["variant_label"] = df["clean_title"]
    return df


def _build_dimensions_display(row):
    return row.get("dimensions_str") or ""


def _build_specs_summary(row, dimensions):
    return " · ".join(str(x) for x in
        (row.get("primary_material"), row.get("color_spec"), dimensions)
        if isinstance(x, str) and x)
