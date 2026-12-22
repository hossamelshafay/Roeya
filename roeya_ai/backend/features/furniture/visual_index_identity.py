"""Resolve legacy embedding IDs against original identities without editing data.

The supplied trained index predates lossless catalog recovery. Some IDs lost their
leading zeros before export. Restore only a unique, corroborated original ID;
never invent an identifier by padding it to an assumed width.
"""
from functools import lru_cache
from pathlib import Path
import json

from backend.core.config import ROOT_DIR
from backend.core.resources import ResourceUnavailable, require_files
from backend.features.furniture.dataset_integrity import validate_product_ids


@lru_cache(maxsize=1)
def original_product_ids():
    source = Path(ROOT_DIR) / "data/products-us.jsonl"
    require_files(source)
    with source.open(encoding="utf-8") as stream:
        ids = [json.loads(line)["product_id"] for line in stream if line.strip()]
    try:
        return tuple(validate_product_ids(ids))
    except ValueError:
        raise ResourceUnavailable("SOURCE_IDENTITY_INVALID", ["original product_id values"]) from None


def resolve_embedding_ids(index_ids, source_ids):
    try:
        index_ids = validate_product_ids(index_ids)
        source_ids = validate_product_ids(source_ids)
    except ValueError:
        raise ResourceUnavailable("VISUAL_INDEX_INVALID", ["unique original string identities"]) from None
    originals = set(source_ids)
    aliases = {}
    for pid in source_ids:
        if pid.isascii() and pid.isdecimal():
            aliases.setdefault(str(int(pid)), []).append(pid)
    resolved, repaired = [], 0
    for legacy in index_ids:
        if legacy in originals:
            canonical = legacy
        else:
            candidates = aliases.get(str(int(legacy)), []) if legacy.isascii() and legacy.isdecimal() else []
            if len(candidates) != 1:
                raise ResourceUnavailable("VISUAL_INDEX_INVALID", ["embedding ID missing or ambiguous in original source"])
            canonical = candidates[0]
            repaired += 1
        resolved.append(canonical)
    if len(set(resolved)) != len(resolved):
        raise ResourceUnavailable("VISUAL_INDEX_INVALID", ["multiple embedding rows resolve to one product"])
    return resolved, repaired
