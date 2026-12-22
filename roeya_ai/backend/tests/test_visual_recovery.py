"""Real recovered index metadata and isolated identity ambiguity regressions.

These are not neural inference substitutes. Actual tensor invocation still needs
the compatible compiled runtime and is tested separately when available.
"""
import ast
import base64
import json
from pathlib import Path
import struct
import zipfile

from backend.core.config import ROOT_DIR
from backend.core.resources import ResourceUnavailable
from backend.features.furniture.visual_bundle import validate_visual_metadata, visual_status
from backend.features.furniture.visual_index_identity import original_product_ids, resolve_embedding_ids


def reject(index, source):
    try:
        resolve_embedding_ids(index, source)
    except ResourceUnavailable as error:
        assert error.code == "VISUAL_INDEX_INVALID"
        return
    raise AssertionError("Ambiguous or invented embedding identity was accepted")


def test_exact_source_ids_and_unique_legacy_aliases_are_preserved():
    ids, repaired = resolve_embedding_ids(["437153", "10580070"], ["00437153", "10580070"])
    assert ids == ["00437153", "10580070"] and repaired == 1
    ids, repaired = resolve_embedding_ids(["00437153"], ["00437153"])
    assert ids == ["00437153"] and repaired == 0


def test_ambiguous_missing_and_duplicate_embedding_ids_fail_closed():
    reject(["123"], ["00123", "0123"])
    reject(["123"], ["99999999"])
    reject(["123", "00123"], ["00123"])
    reject([123], ["00123"])
    reject(["12/3"], ["00123"])


def test_original_index_ids_rejoin_source_without_regenerating_embeddings():
    path = Path(ROOT_DIR) / "output_dl/catalog_embeddings.npz"
    with zipfile.ZipFile(path) as archive:
        assert set(archive.namelist()) == {"embeddings.npy", "product_ids.npy", "product_group_ids.npy", "ui_category_ids.npy"}
        with archive.open("product_ids.npy") as stream:
            magic = stream.read(8)
            assert magic[:6] == b"\x93NUMPY"
            length = struct.unpack("<H", stream.read(2))[0]
            header = ast.literal_eval(stream.read(length).decode("latin1").strip())
            assert header == {"descr": "<U8", "fortran_order": False, "shape": (27757,)}
            data = stream.read()
    ids = [data[i:i+32].decode("utf-32le").rstrip("\x00") for i in range(0, len(data), 32)]
    resolved, repaired = resolve_embedding_ids(ids, original_product_ids())
    assert len(resolved) == len(set(resolved)) == 27757
    assert repaired == 2803
    assert sum(value.startswith("0") for value in resolved) == 2803


def test_recovered_metadata_is_nine_class_furniture_not_nineteen_class_style():
    meta = validate_visual_metadata()
    assert len(meta["class_ids"]) == 9 and meta["img_size"] == 160
    assert meta["chosen_model"] == "ensemble"
    assert set(meta["backend_categories"]["cabinets_storage"]) == {
        "storage_organization", "kitchen_furniture", "bathroom_furniture"}
    status = visual_status()
    assert status["artifacts_present"]
    # Another integration test may already have completed real inference in this
    # process. Without a runtime, file presence must never imply verification.
    if not status["runtime_present"]:
        assert not status["inference_verified"]


def test_unknown_class_is_rejected_before_loading_the_runtime():
    from backend.app import create_app
    from backend.tests.offline_client import OfflineClient
    from backend.api import visual_search_routes
    image = next((Path(ROOT_DIR) / "dataset").glob("*.jpg")).read_bytes()
    previous = visual_search_routes.require_visual_bundle

    def unexpected_runtime_load():
        raise AssertionError("An invalid class attempted to load the inference runtime")

    visual_search_routes.require_visual_bundle = unexpected_runtime_load
    try:
        response = OfflineClient(create_app().test_client()).post("/furniture/visual-search", json={
            "image_data_uri": "data:image/jpeg;base64," + base64.b64encode(image).decode(),
            "selected_class": "unknown_furniture_class",
        })
        assert response.status_code == 400
        assert response.json["error_code"] == "INVALID_IMAGE_OR_CLASS"
    finally:
        visual_search_routes.require_visual_bundle = previous


def test_restored_bundle_has_honest_uploaded_photo_api_behavior():
    from backend.app import create_app
    from backend.tests.offline_client import OfflineClient
    image = next((Path(ROOT_DIR) / "dataset").glob("*.jpg")).read_bytes()
    response = OfflineClient(create_app().test_client()).post("/furniture/visual-search", json={
        "image_data_uri": "data:image/jpeg;base64," + base64.b64encode(image).decode(),
        "selected_class": "lighting", "limit": 2,
    })
    if not visual_status()["runtime_present"]:
        assert response.status_code == 503
        assert response.json["error_code"] == "VISUAL_SEARCH_UNAVAILABLE"
        assert response.json["missing_resources"] == ["ai_edge_litert or compatible TensorFlow runtime"]
        assert "recommendations" not in response.json
    else:
        # In a complete environment this performs actual inference and retrieval;
        # only the identity provider is an isolated test fixture.
        assert response.status_code == 200
        assert response.json["visual_embeddings_active"]
        assert response.json["recommendations"]
        assert all(row["product_id"] in set(original_product_ids()) for row in response.json["recommendations"])
