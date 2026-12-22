"""Run offline suites only, blocking outbound sockets even if credentials exist.

Works without pytest. Compiled-runtime failures are reported as blockers, never
passes. No test may contact an external provider, Firebase or the public internet.
"""
import importlib
import inspect
import json
import os
from pathlib import Path
import socket
import sys
import traceback

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "roeya_ai"))


def offline(*args, **kwargs):
    raise RuntimeError("External networking is disabled by the offline test runner")


socket.socket.connect = offline
socket.create_connection = offline
os.environ["ROEYA_RUN_PAID_TESTS"] = "0"
results = []
modules = ["test_audit_repairs", "test_dataset_identity_source", "test_image_catalog",
           "test_implementation", "test_product_details", "test_visual_recovery", "test_furniture_ml",
           "test_furniture_translations", "test_app_fallback", "test_cloudflare_service",
           "test_image_prompt_service", "test_prompt_builder_and_schema", "test_dataset_integrity", "test_style_analysis"]
try:
    import unittest
except ImportError:
    unittest = None

for name in modules:
    try:
        module = importlib.import_module("backend.tests." + name)
    except ImportError as error:
        results.append({"suite": name, "status": "BLOCKED", "reason": str(error).splitlines()[0]})
        continue
    except Exception as error:
        results.append({"suite": name, "status": "FAILED", "reason": type(error).__name__})
        traceback.print_exc()
        continue
    for test_name, test in inspect.getmembers(module, inspect.isfunction):
        if not test_name.startswith("test_") or inspect.signature(test).parameters:
            continue
        try:
            test()
            results.append({"test": name + "." + test_name, "status": "PASSED"})
        except ImportError as error:
            results.append({"test": name + "." + test_name, "status": "BLOCKED", "reason": str(error).splitlines()[0]})
        except Exception as error:
            results.append({"test": name + "." + test_name, "status": "FAILED", "reason": type(error).__name__})
            traceback.print_exc()
    if unittest:
        suite = unittest.defaultTestLoader.loadTestsFromModule(module)
        result = unittest.TextTestRunner(verbosity=2).run(suite)
        results.append({"suite": name, "status": "PASSED" if result.wasSuccessful() else "FAILED",
                        "tests_run": result.testsRun, "skipped": len(result.skipped)})

out = ROOT / "reports/implementation/backend_offline_results.json"
out.parent.mkdir(parents=True, exist_ok=True)
out.write_text(json.dumps(results, indent=2), encoding="utf-8")
counts = {status: sum(row["status"] == status for row in results) for status in ("PASSED", "FAILED", "BLOCKED")}
print(json.dumps({"results": str(out), **counts}), flush=True)
if counts["FAILED"]:
    raise SystemExit(1)
if counts["BLOCKED"]:
    raise SystemExit(2)
