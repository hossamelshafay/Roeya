"""No runtime downloads or fallback models; require the original complete export."""
from pathlib import Path
import importlib.util
import json
from backend.core.config import ROOT_DIR
from backend.core.resources import ResourceUnavailable

_verified_signature = None


def bundle_signature():
    directory = Path(ROOT_DIR) / "output_dl"
    return tuple((name, (directory / name).stat().st_size, (directory / name).stat().st_mtime_ns)
                 for name in ("class_names.json", "model_search.tflite", "catalog_embeddings.npz")
                 if (directory / name).is_file())


def record_verified_inference():
    global _verified_signature
    _verified_signature = bundle_signature()


def visual_status():
    directory = Path(ROOT_DIR) / "output_dl"
    files = ["class_names.json", "model_search.tflite", "catalog_embeddings.npz"]
    missing = [f"output_dl/{x}" for x in files if not (directory / x).is_file()]
    runtime = any(importlib.util.find_spec(x) is not None for x in ("ai_edge_litert", "tensorflow"))
    return {"artifacts_present": not missing, "runtime_present": runtime,
            "inference_verified": not missing and _verified_signature == bundle_signature(), "missing_resources": missing +
            ([] if runtime else ["ai_edge_litert or compatible TensorFlow runtime"])}


def require_visual_bundle():
    status = visual_status()
    # Validate restored metadata even when the compiled interpreter is unavailable.
    if status["artifacts_present"]:
        validate_visual_metadata()
    if status["missing_resources"]:
        raise ResourceUnavailable("VISUAL_SEARCH_UNAVAILABLE", status["missing_resources"])


def validate_visual_metadata():
    try:
        meta = json.loads((Path(ROOT_DIR) / "output_dl/class_names.json").read_text(encoding="utf-8-sig"))
        ids, mapping = meta["class_ids"], meta["backend_categories"]
        from backend.features.furniture.taxonomy import UI_CATEGORY_NAMES
        if (not isinstance(ids, list) or len(ids) < 3 or len(set(ids)) != len(ids)
                or set(ids) != set(mapping) or any(not isinstance(x, str) for x in ids)
                or any(not isinstance(mapping[x], list) or not mapping[x]
                       or not set(mapping[x]) <= set(UI_CATEGORY_NAMES) for x in ids)
                or type(meta["img_size"]) is not int or not 16 <= meta["img_size"] <= 1024
                or not 0 <= float(meta.get("low_confidence_threshold", .5)) <= 1):
            raise ValueError()
        if meta.get("input") != "float32 RGB, NHWC, 0-255 (rescaling is inside the model)":
            raise ValueError()
        return meta
    except (ValueError, KeyError, TypeError, OSError):
        raise ResourceUnavailable("VISUAL_BUNDLE_INVALID", ["class_names.json: class mapping, threshold and preprocessing metadata"]) from None
