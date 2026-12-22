"""Lossless source identities and guarded writes for furniture data exports."""
from __future__ import annotations

from datetime import datetime, timezone
from decimal import Decimal
import hashlib
import json
from pathlib import Path
import re
import shutil


def validate_product_ids(values, *, unique=True):
    """Reject damaged identities; casting an integer back to text cannot repair it."""
    ids = list(values)
    if any(not isinstance(value, str) or not value or value != value.strip() for value in ids):
        raise ValueError("product_id must contain nonempty original strings, never numeric values/nulls")
    if unique and len(set(ids)) != len(ids):
        raise ValueError("Duplicate product_id values")
    return ids


def read_source_records(path):
    with Path(path).open(encoding="utf-8") as stream:
        records = [json.loads(line) for line in stream if line.strip()]
    validate_product_ids(row["product_id"] for row in records)
    urls = [row["source_url"] for row in records]
    if any(not isinstance(url, str) or not url for url in urls) or len(set(urls)) != len(urls):
        raise ValueError("Source URLs must be present and unique for unambiguous recovery")
    return records


def read_product_jsonl(path):
    import pandas as pd
    records = read_source_records(path)
    frame = pd.read_json(path, lines=True, dtype={"product_id": "string"})
    if validate_product_ids(frame["product_id"]) != [row["product_id"] for row in records]:
        raise ValueError("pandas JSONL identity read differs from original JSON records")
    return frame


def materials_text(value):
    """Missing source materials stay null in persisted data."""
    if isinstance(value, (list, tuple)) and len(value):
        return ", ".join(value)
    return None


def clean_title(value):
    return re.sub(r"\s*-\s*IKEA US$", "", value).strip()


def match_source_record(row, by_url):
    """Match by exact unique URL, corroborated by title, price and full image list."""
    source = by_url.get(row["source_url"])
    if source is None:
        raise ValueError("No authoritative source record for exported source_url")
    if "title" in row and row["title"] != source["title"]:
        raise ValueError("Source title mismatch")
    if "clean_title" in row and row["clean_title"] not in {clean_title(source["title"]), source["title"]}:
        raise ValueError("Source clean_title mismatch")
    if Decimal(str(row["price"])) != Decimal(source["price"]):
        raise ValueError("Source price mismatch")
    if list(row["image_urls"]) != source["image_urls"]:
        raise ValueError("Source image relationship mismatch")
    if "primary_image" in row and row["primary_image"] != next(iter(source["image_urls"]), ""):
        raise ValueError("Source primary_image mismatch")
    return source


def restore_source_identity(frame, records):
    """Recover only evidenced IDs; retain row order, all columns and image associations."""
    import pandas as pd
    by_url = {row["source_url"]: row for row in records}
    matched = [match_source_record(row, by_url) for row in frame.to_dict("records")]
    ids = validate_product_ids(row["product_id"] for row in matched)
    repaired = frame.copy()
    repaired["product_id"] = pd.array(ids, dtype="string")
    repaired["materials_text"] = [materials_text(row.get("materials")) for row in matched]
    # Source list values are preserved, including empty lists; flattened missing text is null.
    return repaired, {
        "rows": len(frame),
        "restored_ids": sum(old != new for old, new in zip(frame["product_id"], ids)),
        "missing_materials": int(repaired["materials_text"].isna().sum()),
        "match_basis": "unique exact source_url, corroborated by title, price, image_urls and primary_image",
    }


def sha256(path):
    digest = hashlib.sha256()
    with Path(path).open("rb") as stream:
        for chunk in iter(lambda: stream.read(1024 * 1024), b""):
            digest.update(chunk)
    return digest.hexdigest()


def backup_file(path):
    path = Path(path)
    if not path.exists():
        return None
    stamp = datetime.now(timezone.utc).strftime("%Y%m%dT%H%M%S%fZ")
    backup = path.parent / "backups" / (path.name + "." + stamp + ".bak")
    backup.parent.mkdir(parents=True, exist_ok=True)
    shutil.copy2(path, backup)
    if sha256(path) != sha256(backup):
        raise IOError("Backup hash mismatch")
    return backup


def write_parquet_with_backup(frame, path):
    import pandas as pd
    from pandas.testing import assert_frame_equal
    if "product_id" in frame:
        validate_product_ids(frame["product_id"])
    path = Path(path)
    path.parent.mkdir(parents=True, exist_ok=True)
    temporary = path.with_name(path.name + ".pending")
    try:
        frame.to_parquet(temporary, index=False)
        loaded = pd.read_parquet(temporary)
        assert_frame_equal(frame.reset_index(drop=True), loaded, check_dtype=False)
        backup = backup_file(path)
        temporary.replace(path)
        return backup
    finally:
        temporary.unlink(missing_ok=True)
