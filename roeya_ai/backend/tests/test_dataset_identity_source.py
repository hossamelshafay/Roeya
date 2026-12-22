"""Source matching regressions, runnable without pandas or model dependencies."""
from backend.features.furniture.dataset_integrity import (
    clean_title, match_source_record, materials_text, validate_product_ids,
)


def sample():
    source = {"product_id": "00123456", "source_url": "https://example.test/product/00123456/",
              "title": "SAME chair - IKEA US", "price": "10.00",
              "image_urls": ["images-us/a.jpg", "images-us/b.jpg"], "materials": []}
    row = {**source, "product_id": "123456", "price": 10.0,
           "clean_title": "SAME chair", "primary_image": "images-us/a.jpg"}
    return source, row


def rejects(call):
    try:
        call()
    except ValueError:
        return
    raise AssertionError("Expected ValueError")


def test_recovers_exact_source_string_with_zeroes():
    source, row = sample()
    assert match_source_record(row, {source["source_url"]: source})["product_id"] == "00123456"


def test_never_accepts_title_only_matching():
    source, row = sample()
    row["source_url"] = "https://example.test/unknown"
    rejects(lambda: match_source_record(row, {source["source_url"]: source}))


def test_rejects_mismatched_price_title_and_image_group():
    source, row = sample()
    for field, value in (("price", 12), ("title", "another product"),
                         ("image_urls", ["images-us/b.jpg"]), ("primary_image", "images-us/b.jpg")):
        rejects(lambda: match_source_record({**row, field: value}, {source["source_url"]: source}))


def test_rejects_numeric_null_blank_and_duplicate_ids():
    for values in ([123456], [None], [""], [" 00123456"], ["00123456", "00123456"]):
        rejects(lambda: validate_product_ids(values))
    assert validate_product_ids(["00123456", "123456"]) == ["00123456", "123456"]


def test_materials_missing_is_null_and_known_is_preserved():
    assert materials_text([]) is None and materials_text(None) is None
    assert materials_text(["Steel", "Oak"]) == "Steel, Oak"
    source, row = sample()
    assert clean_title(source["title"]) == "SAME chair"
