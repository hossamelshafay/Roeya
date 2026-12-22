"""Execute actual audit regression functions, without optional test frameworks."""
import importlib
import json
import logging
from pathlib import Path
import sys
import traceback

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT/'roeya_ai'))
if sys.version_info[:2] == (3, 10):
    sys.path.append(str(ROOT/'roeya_ai/.venv/Lib/site-packages'))
logging.disable(logging.CRITICAL)
module = importlib.import_module('backend.tests.test_audit_repairs')
checks = []
for name in sorted(vars(module)):
    if not name.startswith('test_'):
        continue
    try:
        getattr(module, name)()
        checks.append({'test': name, 'status': 'PASSED'})
    except Exception as exc:
        checks.append({'test': name, 'status': 'FAILED', 'exception': type(exc).__name__})
        traceback.print_exc()
out = ROOT/'reports/audit'
out.mkdir(parents=True, exist_ok=True)
(out/'repair_tests.json').write_text(json.dumps(checks, indent=2), encoding='utf-8')
print(json.dumps(checks, indent=2), flush=True)
if any(c['status'] != 'PASSED' for c in checks):
    raise SystemExit(1)
