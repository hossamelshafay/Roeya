"""Read-only details assembled from the recovered catalog and original source.

Variant grouping is conservative title/category matching, not a manufacturer
variant relationship. Missing source fields stay empty; no metadata is invented.
"""
from functools import lru_cache
import json
import math
from pathlib import Path
import re

from backend.core.config import ROOT_DIR
from backend.core.resources import ResourceUnavailable, require_furniture_data, require_files
from backend.features.furniture.dataset_integrity import validate_product_ids, clean_title
from backend.features.furniture.product_images import product_image_url
from backend.features.furniture.translations import translate_recommendations_payload


def _text(value):
    return value.strip() if isinstance(value, str) else ""


def _lines(value):
    if isinstance(value, list):
        return "\n".join(_text(x) for x in value if _text(x))
    return _text(value)


def _base(row):
    return _text(row.get("clean_title")).split(",", 1)[0].strip()


def category_id(row):
    from backend.features.furniture.catalog_service import _map_ui_category
    return _map_ui_category(row) or ""


@lru_cache(maxsize=1)
def load_detail_records():
    require_furniture_data()
    import pandas as pd
    path = Path(ROOT_DIR) / "data/processed/furniture_catalog.parquet"
    frame = pd.read_parquet(path)
    validate_product_ids(frame["product_id"])
    records = {row["product_id"]: row for row in frame.to_dict("records")}
    source = Path(ROOT_DIR) / "data/products-us.jsonl"
    require_files(source)
    seen = set()
    with source.open(encoding="utf-8") as stream:
        for line in stream:
            raw = json.loads(line)
            pid = raw.get("product_id")
            if not isinstance(pid, str) or not pid or pid in seen:
                raise ResourceUnavailable("SOURCE_IDENTITY_INVALID", ["products-us.jsonl: product_id"])
            seen.add(pid)
            if pid in records:
                row = records[pid]
                if (raw.get("source_url") != row.get("source_url")
                        or clean_title(raw.get("title", "")) != row.get("clean_title")):
                    raise ResourceUnavailable("SOURCE_IDENTITY_MISMATCH", ["catalog/source title and URL"])
                records[pid]["source"] = raw
    if set(records) - seen:
        raise ResourceUnavailable("SOURCE_IDENTITY_MISMATCH", ["catalog IDs absent from original source"])
    groups = {}
    for pid, row in records.items():
        key = (_base(row), _text(row.get("top_category")), _text(row.get("sub_category")))
        groups.setdefault(key, []).append(pid)
    return records, groups


def _variant(row):
    pid = row["product_id"]
    raw = row.get("source", {})
    price = float(row["price_egp"])
    if not math.isfinite(price) or price < 0:
        raise ResourceUnavailable("CATALOG_PRICE_INVALID", ["price_egp"])
    title = _text(row.get("clean_title"))
    label = title.split(",", 1)[1].strip() if "," in title else title
    images = []
    candidates = [row.get("primary_image"), *(raw.get("image_urls") or [])]
    for value in candidates:
        url = product_image_url(value) if isinstance(value, str) else ""
        if url and url not in images:
            images.append(url)
    # Dimensions are retained verbatim from the catalog title, without guessing axes.
    dimensions = re.search(r'(?:\d[^,]*["\u2033]|\d[^,]*\bcm\b)', label)
    tree = raw.get("category_tree") or []
    category = _text(row.get("sub_category"))
    ui_id = category_id(row)
    result = {
        "product_id": pid, "name": title, "product_base_name": _base(row),
        "variant_label": label, "price_egp": round(price, 2), "currency": "EGP",
        "image_url": images[0] if images else "", "images": images,
        "description": _text(row.get("description")),
        "materials_text": _lines(raw.get("materials")) or _text(row.get("materials_text")),
        "good_to_know": _lines(raw.get("good_to_know")),
        "care_instructions": _lines(raw.get("care_instructions")),
        "dimensions_display": dimensions.group(0).strip() if dimensions else "",
        "product_url": _text(row.get("source_url")), "category": category,
        "ui_category_id": ui_id, "furniture_type": tree[3] if len(tree) > 3 else "",
        "specifications": label,
    }
    translated = translate_recommendations_payload({"recommendations": [result]})
    return translated["recommendations"][0]


def get_product_details(identifier):
    if not isinstance(identifier, str) or not re.fullmatch(r"[A-Za-z0-9_-]{1,64}", identifier):
        raise ValueError("Invalid product identifier.")
    records, groups = load_detail_records()
    row = records.get(identifier)
    if row is None:
        raise KeyError(identifier)
    key = (_base(row), _text(row.get("top_category")), _text(row.get("sub_category")))
    variants = [_variant(records[pid]) for pid in groups[key]]
    variants.sort(key=lambda x: (x["price_egp"], x["product_id"]))
    selected = next(x for x in variants if x["product_id"] == identifier)
    return {
        "selected_product_id": identifier, "product_base_name": _base(row),
        "selected_variant": selected, "variants": variants, "variant_count": len(variants),
        "grouping_method": "catalog_title_and_category",
        "images": [{"image_url": image, "variant_product_id": variant["product_id"]}
                   for variant in variants for image in variant["images"]],
    }
