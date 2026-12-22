"""Regressions for real pandas identity serialization, ranking and null handling."""
from pathlib import Path
import tempfile
import unittest
from unittest.mock import patch

import pandas as pd

from backend.features.furniture.dataset_integrity import (
    read_product_jsonl, restore_source_identity, write_parquet_with_backup,
)
from backend.features.furniture import catalog_service as catalog
from backend.features.furniture import recommendation_service as recommendations
from backend.core.resources import ResourceUnavailable


class DatasetIntegrityTests(unittest.TestCase):
    def source(self):
        return [dict(product_id=pid, source_url="https://example.test/" + pid,
                     title="SAME chair - IKEA US", price="10", materials=materials,
                     image_urls=["images-us/" + pid + ".jpg", "images-us/" + pid + "-side.jpg"])
                for pid, materials in (("00123456", []), ("123456", ["Steel"]))]

    def test_jsonl_read_does_not_merge_zero_prefixed_and_numeric_looking_ids(self):
        import json
        with tempfile.TemporaryDirectory() as directory:
            path = Path(directory) / "source.jsonl"
            path.write_text("\n".join(json.dumps(row) for row in self.source()), encoding="utf-8")
            frame = read_product_jsonl(path)
            self.assertEqual(list(frame.product_id), ["00123456", "123456"])

    def test_recovery_and_backup_roundtrip_preserve_image_groups(self):
        source = self.source()
        frame = pd.DataFrame(source)
        frame["product_id"] = ["123456", "123456"]
        frame["price"] = 10.0
        frame["materials_text"] = ["Unknown", "Steel"]
        repaired, evidence = restore_source_identity(frame, source)
        self.assertEqual(evidence["restored_ids"], 1)
        self.assertTrue(pd.isna(repaired.iloc[0].materials_text))
        with tempfile.TemporaryDirectory() as directory:
            path = Path(directory) / "catalog.parquet"
            frame.to_parquet(path, index=False)
            old = path.read_bytes()
            backup = write_parquet_with_backup(repaired, path)
            self.assertEqual(backup.read_bytes(), old)
            loaded = pd.read_parquet(path)
            self.assertEqual(list(loaded.product_id), ["00123456", "123456"])
            self.assertEqual(list(loaded.iloc[0].image_urls), source[0]["image_urls"])

    def candidates(self):
        frame = pd.DataFrame(self.source())
        defaults = dict(clean_title="SAME chair", description="Example product", sub_category="Dining furniture", furniture_type="Chair",
                        primary_material=None, materials_text=None, upholstery_material="none",
                        finish_type="standard", color_spec=None, bed_size="none", mattress_firmness="none",
                        configuration="standard", product_range="SAME", dimensions_str="", dim_max=20.0,
                        n_seats=0, n_doors=0, n_drawers=0, n_shelves=0, has_storage=0,
                        price=10.0, price_egp=545.0)
        for key, value in defaults.items():
            frame[key] = value
        frame["primary_image"] = [images[0] for images in frame.image_urls]
        return frame

    def test_same_title_products_and_multiple_images_survive_ranking_and_pagination(self):
        frame = self.candidates()
        # Duplicate retrieval row for one product must not create a second recommendation.
        frame = pd.concat([frame, frame.iloc[[0]]], ignore_index=True)
        with patch.object(recommendations, "get_catalog_subset", return_value=frame):
            payload = {"category": "tables_chairs", "predicted_price_egp": 545.0}
            result = recommendations.recommend_furniture(payload, limit=1)
            page2 = recommendations.recommend_furniture(payload, limit=1, offset=1)
            self.assertEqual(result["total_matches"], 2)
            self.assertTrue(result["has_more"])
            self.assertEqual([result["recommendations"][0]["product_id"],
                              page2["recommendations"][0]["product_id"]], ["00123456", "123456"])
            self.assertIsNone(result["recommendations"][0]["material"])
            self.assertNotIn("None", result["recommendations"][0]["specifications"])
            self.assertEqual(len(frame.iloc[0].image_urls), 2)

    def test_all_null_materials_safe_for_scoring_filtering_and_fallback(self):
        frame = self.candidates()
        self.assertEqual(list(recommendations._compute_spec_score(frame, {"material": "Steel"})), [0, 0])
        with patch.object(recommendations, "get_catalog_subset", return_value=frame):
            result = recommendations.recommend_furniture({"category": "tables_chairs", "material": "Steel",
                                                           "predicted_price_egp": 545.0})
            self.assertEqual(result["total_matches"], 2)
            self.assertTrue(result["fallback_used"])
        self.assertEqual(catalog._extract_two_materials(None), (None, None))

    def test_catalog_rejects_numeric_duplicate_and_unmatched_join_ids(self):
        base = self.candidates()
        base["top_category"] = "Tables & chairs"
        clean = pd.DataFrame({"product_id": ["00123456", "123456"],
                              "category_tree": [["Products", "Tables & chairs"]] * 2,
                              "category_depth": [2, 2]})
        invalid = []
        numeric = base.copy()
        numeric["product_id"] = [123456, 654321]
        invalid.append((numeric, clean))
        duplicate = base.copy()
        duplicate["product_id"] = ["00123456", "00123456"]
        invalid.append((duplicate, clean))
        invalid.append((base, clean.iloc[[0]]))
        duplicate_clean = pd.concat([clean, clean.iloc[[0]]])
        invalid.append((base, duplicate_clean))
        try:
            for exported, hierarchy in invalid:
                catalog.load_furniture_catalog.cache_clear()
                with patch.object(catalog, "require_files"), patch.object(catalog.pd, "read_parquet", side_effect=[exported, hierarchy]):
                    with self.assertRaises(ResourceUnavailable) as caught:
                        catalog.load_furniture_catalog()
                    self.assertEqual(caught.exception.code, "CATALOG_IDENTITY_INVALID")
        finally:
            catalog.load_furniture_catalog.cache_clear()


if __name__ == "__main__":
    unittest.main()
