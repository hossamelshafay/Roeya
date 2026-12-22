"""Warm the existing production loaders/routes in the serving process only."""
import base64
from io import BytesIO
import importlib.util
import logging
from pathlib import Path
import sys
import time

from launcher_common import BACKEND


def configure_backend():
    sys.path.insert(0, str(BACKEND))
    # Never fetch pretrained weights while checking the existing trained export.
    import os
    os.environ['HF_HUB_OFFLINE'] = '1'
    os.environ['TRANSFORMERS_OFFLINE'] = '1'
    from backend.core import config
    config.load_env()
    account, token, _ = config.get_cloudflare_raw_config()
    secrets = [config.get_gemini_api_key(), account, token]

    class Redact(logging.Filter):
        def filter(self, record):
            message = record.getMessage()
            for value in secrets:
                if value:
                    message = message.replace(value, '[REDACTED]')
            record.msg, record.args = message, ()
            # Exceptions can carry credential-bearing URLs or provider bodies.
            record.exc_info = None
            return True

    logging.basicConfig(level=logging.INFO,
                        format='%(asctime)s %(levelname)s %(name)s: %(message)s')
    for handler in logging.getLogger().handlers:
        handler.addFilter(Redact())
    for name in ('httpx', 'httpcore', 'google_genai'):
        logging.getLogger(name).setLevel(logging.WARNING)
    return config


def warmup(app, publish, stop, remote=False):
    """Real inference, never just file existence. Each result is independent."""
    client = app.test_client()
    failures = []

    def check(name, operation):
        if stop.is_set():
            return None
        publish(name, 'LOADING', 'Checking in the serving process')
        started = time.monotonic()
        try:
            detail = operation()
            publish(name, 'READY', detail, verified_at=time.time(),
                    seconds=round(time.monotonic() - started, 2))
            return detail
        except Exception as exc:
            # Deliberately never serialize the exception text/provider response.
            code = getattr(exc, 'code', type(exc).__name__)
            resources = getattr(exc, 'resources', None)
            detail = f'{code}' + (': ' + '; '.join(resources) if resources else '')
            publish(name, 'BLOCKED', detail, seconds=round(time.monotonic() - started, 2))
            failures.append(name)
            return None

    def require(condition, message):
        if not condition:
            raise RuntimeError(message)

    def request(path, payload=None):
        response = client.get(path) if payload is None else client.post(path, json=payload)
        if response.status_code != 200:
            from backend.core.resources import ResourceUnavailable
            value = response.get_json(silent=True) or {}
            raise ResourceUnavailable(value.get('error_code', f'HTTP_{response.status_code}'),
                                      value.get('missing_resources', [path]))
        return response.get_json()

    check('Flask application', lambda: 'Application imported; /api/health=' +
          request('/api/health')['status'])

    def price():
        from backend.features.furniture.prediction_service import load_price_model
        model = load_price_model()
        require(model is load_price_model(), 'Model is not cached')
        result = request('/furniture/predict', {'category': 'tables_chairs',
                         'width': 100, 'depth': 30, 'height': 30})
        require(result['currency'] == 'EGP' and result['predicted_price_egp'] > 0, 'Invalid prediction')
        return f'Cached CatBoost pipeline; actual inference EGP {result["predicted_price_egp"]}'

    check('CatBoost furniture price', price)

    def recommendations():
        categories = request('/furniture/categories')['categories']
        count = 0
        for category in categories:
            result = request('/furniture/recommend', {'category': category['id'], 'limit': 1,
                             'offset': 0, 'predicted_price_egp': 20000})
            products = result['recommendations']
            require(products, 'Empty recommendations')
            item = products[0]
            require(item['category'] and item['category_ar'], 'Missing categories')
            with client.get(item['image_url']) as image:
                require(image.status_code == 200 and image.mimetype.startswith('image/')
                        and len(image.data) > 0, 'Image unavailable')
            count += len(products)
        return f'{len(categories)} categories, {count} recommendations and real images checked'

    check('Furniture catalog and recommendations', recommendations)

    def image_catalog():
        value = request('/furniture/catalog/status')
        from backend.features.furniture.image_catalog_service import load_catalog
        _, products, vectors, _ = load_catalog()
        require(products and vectors, 'Derived catalog or visual descriptors unavailable')
        seed = next(iter(vectors))
        result = request('/furniture/catalog/recommend', {'product_id': seed,
                         'method': 'visual', 'limit': 1})
        require(result['recommendations'], 'Visual retrieval failed')
        return f'{len(products)} products, {value["visual_indexed_products"]} cached descriptors; real retrieval passed'

    check('Image catalog and visual descriptors', image_catalog)

    # Style analysis is hosted; startup must never require retired local weights
    # or silently add a billable classification probe.
    publish('Interior style analysis', 'UNVERIFIED',
            'Gemini structured image analysis; explicit live verification required')
    failures.append('Interior style analysis')

    if remote:
        check('Gemini text and vision', verify_gemini)
        check('Cloudflare FLUX image generation', verify_cloudflare)
    else:
        for name in ('Gemini text and vision', 'Cloudflare FLUX image generation'):
            publish(name, 'UNVERIFIED', 'Remote inference explicitly disabled; no readiness claim')
            failures.append(name)

    return failures


def verify_gemini():
    from backend.core import config
    from backend.providers.gemini_provider import (call_vision_model,
                                                   create_gemini_client,
                                                   generate_json_content)
    image = synthetic_image()
    client = create_gemini_client(timeout_ms=25000)
    try:
        text = generate_json_content(client, 'Return JSON only: {"ready": true}.', temperature=0)
        if not (text.text or '').strip():
            raise RuntimeError('Gemini text returned an empty result')
        vision = call_vision_model(client, image, 'image/png',
                                   'Describe this synthetic color-grid test image in one short sentence.')
        if not vision:
            raise RuntimeError('Gemini vision returned an empty result')
    finally:
        client.close()
    return 'Hosted text and vision inference verified using a synthetic image; no local model process'


def synthetic_image():
    """Generate a disposable geometric fixture in memory; never read product data."""
    from PIL import Image, ImageDraw
    image = Image.new('RGB', (224, 224), '#eee5d5')
    drawing = ImageDraw.Draw(image)
    for row, color in enumerate(('#152743', '#ba8655', '#82967a', '#c76853')):
        drawing.rectangle((20 + row * 7, 24 + row * 43, 200 - row * 7,
                           60 + row * 43), fill=color)
    stream = BytesIO()
    image.save(stream, format='PNG')
    image.close()
    return stream.getvalue()


def verify_cloudflare():
    from backend.providers.cloudflare_provider import generate_image
    from backend.utils.image_utils import detect_image_mime
    value = generate_image({'space_type': 'living room', 'style_direction': 'modern'},
                           {'space_type': 'living room', 'interior_style': 'Modern'},
                           width=256, height=256)
    if value.get('image_generation_status') != 'success' or not detect_image_mime(value['image_base64']):
        raise RuntimeError('No valid Cloudflare image returned')
    return 'Hosted FLUX inference verified; real 256x256 image returned; no local model process'
