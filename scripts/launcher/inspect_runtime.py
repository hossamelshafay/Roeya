"""Read-only launcher inventory; never prints environment values or credentials."""
import importlib.util
import json
from pathlib import Path
import sys

ROOT = Path(__file__).resolve().parents[2] / 'roeya_ai'
sys.path.insert(0, str(ROOT))
from backend.core import config
from backend.features.style_analysis import analysis_status

account, token, model = config.get_cloudflare_raw_config()
print(json.dumps({
    'python': sys.version.split()[0],
    'style_analysis': analysis_status(),
    'gemini_configured': not config.is_placeholder(config.get_gemini_api_key()),
    'gemini_text_model': config.get_gemini_text_model(),
    'gemini_vision_model': config.get_gemini_vision_model(),
    'cloudflare_configured': not config.is_placeholder(account) and not config.is_placeholder(token),
    'cloudflare_model': model,
    'modules': {name: importlib.util.find_spec(name) is not None for name in
                ['flask', 'catboost', 'pandas', 'google.genai', 'PIL']},
    'listener_default': config.os.getenv('PORT', config.os.getenv('FLASK_PORT', '5000')),
}, indent=2))
