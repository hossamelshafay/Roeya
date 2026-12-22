"""Offline structural checks for the original trained classifier export format."""
import json
import math
import os
from pathlib import Path

from backend.core.config import ROOT_DIR
from backend.core.resources import ResourceUnavailable
from pipeline.config import CANONICAL_CLASSES


def bundle_path():
    value = os.getenv("ROEYA_CLASSIFIER_DIR", "").strip()
    if not value:
        return None
    path = Path(value).expanduser()
    return (path if path.is_absolute() else Path(ROOT_DIR) / path).resolve()


def bundle_missing(path):
    if path is None:
        return ["ROEYA_CLASSIFIER_DIR: verified evaluation-selected bundle"]
    missing = [name for name in ("roeya_model_meta.json",) if not (path / name).is_file()]
    if not (path / "model.safetensors").is_file() and not (path / "pytorch_model.bin").is_file():
        missing.append("model.safetensors or pytorch_model.bin (trained ROEYA weights)")
    return missing


def _invalid(fields):
    raise ResourceUnavailable("CLASSIFIER_BUNDLE_INVALID", fields)


def _read(path):
    try:
        value = json.loads(path.read_text(encoding="utf-8-sig"))
        if not isinstance(value, dict):
            _invalid([path.name])
        return value
    except (ValueError, OSError):
        _invalid([path.name])


def validate_bundle(path):
    missing = bundle_missing(path)
    if missing:
        raise ResourceUnavailable("CLASSIFIER_UNAVAILABLE", missing)
    return validate_metadata(path)


def validate_metadata(path):
    """Inspect sidecars without importing torch or claiming weights are valid."""
    meta = _read(path / "roeya_model_meta.json")
    try:
        labels = {int(k): v for k, v in meta["id2label"].items()}
        # Preserve the logit index mapping: never sort/relabel a trained head.
        if (set(labels) != set(range(19)) or set(labels.values()) != set(CANONICAL_CLASSES)
                or meta["num_classes"] != 19):
            _invalid(["roeya_model_meta.json: 19-class id2label"])
        ordered = [labels[i] for i in range(19)]
        if "class_names" in meta and meta["class_names"] != ordered:
            _invalid(["roeya_model_meta.json: class_names order"])
        inverse = {v: i for i, v in labels.items()}
        if "label2id" in meta and meta["label2id"] != inverse:
            _invalid(["roeya_model_meta.json: label2id"])
        if (isinstance(meta["image_size"], bool) or not isinstance(meta["image_size"], int)
                or not 1 <= meta["image_size"] <= 4096):
            _invalid(["roeya_model_meta.json: image_size"])
        for name in ("mean", "std"):
            values = meta[name]
            if (not isinstance(values, list) or len(values) != 3 or
                    any(isinstance(v, bool) or not isinstance(v, (float, int)) or
                        not math.isfinite(v) or (name == "std" and v <= 0) for v in values)):
                _invalid([f"roeya_model_meta.json: {name}"])
        if not all(isinstance(meta[k], str) and meta[k].strip() for k in ("model_key", "model_id")):
            _invalid(["roeya_model_meta.json: architecture identity"])
        if meta["backend"] == "transformers":
            if not (path / "config.json").is_file():
                raise ResourceUnavailable("CLASSIFIER_UNAVAILABLE", ["config.json"])
            config = _read(path / "config.json")
            if "id2label" in config and {int(k): v for k, v in config["id2label"].items()} != labels:
                _invalid(["config.json: id2label differs from exported metadata"])
            if config.get("num_labels", 19) != 19:
                _invalid(["config.json: num_labels"])
        elif meta["backend"] == "timm":
            if not (path / "model.safetensors").is_file():
                raise ResourceUnavailable("CLASSIFIER_UNAVAILABLE", ["model.safetensors"])
        else:
            _invalid(["roeya_model_meta.json: unsupported backend"])
        mappings = path / "label_mappings.json"
        if mappings.is_file():
            exported = _read(mappings)
            if ({int(k): v for k, v in exported["id2label"].items()} != labels or
                    exported.get("label2id", inverse) != inverse or
                    exported.get("class_names", ordered) != ordered):
                _invalid(["label_mappings.json: inconsistent label order"])
        calibration = path / "calibration_params.json"
        if calibration.is_file():
            params = _read(calibration)
            for key, minimum, maximum in (("temperature", 0, math.inf),
                    ("uncertainty_threshold", 0, 1), ("ood_entropy_threshold", 0, math.log(19))):
                if key not in params:
                    continue
                value = params[key]
                if (isinstance(value, bool) or not isinstance(value, (float, int)) or
                        not math.isfinite(value) or value < minimum or value > maximum or
                        (key == "temperature" and value == 0)):
                    _invalid([f"calibration_params.json: {key}"])
    except (KeyError, TypeError, ValueError):
        _invalid(["classifier metadata schema"])
    return meta


def bundle_signature(path):
    return tuple((p.name, p.stat().st_size, p.stat().st_mtime_ns)
                 for p in sorted(path.iterdir()) if p.is_file())
