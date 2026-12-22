"""Offline regressions against actual validators, routes and local product images.

Plain test functions work with pytest or tool/verify_audit_repairs.py. No model,
dataset or prediction fixture is served by production routes.
"""
import base64
from contextlib import contextmanager
import hashlib
import json
import os
from pathlib import Path
import tempfile

from backend.app import create_app
from backend.core import security
from backend.tests.offline_client import OfflineClient
from backend.core.config import ROOT_DIR
from backend.core.resources import ResourceUnavailable, require_files
from backend.features.classifier_bundle import bundle_path, validate_bundle
from backend.features.classifier_bundle import validate_metadata
from backend.features.interior_design.schema import validate_design_request, resolve_preference_conflicts
from pipeline.config import CANONICAL_CLASSES
from backend.features.furniture.input_validation import validate_specs, validate_recommendation
from backend.features.furniture.product_images import find_product_image
from backend.utils.image_utils import decode_data_uri


def actual_image_root():
    for root in (Path(ROOT_DIR)/'dataset',):
        if root.is_dir():
            return root
    raise AssertionError('Original product image directory is unavailable')


def rejects(call, exception=ValueError):
    try:
        call()
    except exception:
        return
    raise AssertionError('Invalid input was accepted')


@contextmanager
def classifier_directory(value):
    old = os.environ.get('ROEYA_CLASSIFIER_DIR')
    try:
        if value is None:
            os.environ.pop('ROEYA_CLASSIFIER_DIR', None)
        else:
            os.environ['ROEYA_CLASSIFIER_DIR'] = value
        yield
    finally:
        if old is None:
            os.environ.pop('ROEYA_CLASSIFIER_DIR', None)
        else:
            os.environ['ROEYA_CLASSIFIER_DIR'] = old


def test_health_and_static_frontend_are_independent_of_ml():
    client = OfflineClient(create_app().test_client())
    response = client.get('/api/health')
    assert response.status_code == 200 and response.json == {'status': 'ok'}
    assert client.get('/').status_code == 200


def test_json_type_rejection_precedes_missing_dependencies():
    client = OfflineClient(create_app().test_client())
    for route in ('/furniture/predict', '/furniture/recommend', '/api/generate-design'):
        for value in ([], [1], None, False, 0, 'text'):
            assert client.post(route, json=value).status_code == 400, (route, type(value))
        assert client.post(route, data='{bad', content_type='application/json').status_code == 400


def test_furniture_invalid_specs():
    base = {'category': 'sofas_armchairs'}
    for key in ('width', 'depth', 'height', 'n_seats', 'n_pieces', 'n_doors', 'n_drawers', 'n_shelves'):
        for value in (True, [], {}, 'NaN', 'Infinity', float('nan'), float('inf'), -1):
            rejects(lambda: validate_specs({**base, key: value}))
    for value in (None, [], {}, True, 'wrong'):
        rejects(lambda: validate_specs({'category': value}))
    for key in ('width', 'depth', 'height'):
        rejects(lambda: validate_specs({**base, key: 0}))
    rejects(lambda: validate_specs({**base, 'n_seats': 1.5}))
    rejects(lambda: validate_specs({**base, 'material': []}))
    rejects(lambda: validate_specs({**base, 'has_storage': 'false'}))
    rejects(lambda: validate_specs({**base, 'width': 1e300, 'depth': 1e300}))
    validate_specs({**base, 'width': 100, 'depth': '10.5', 'n_seats': 2, 'has_storage': False})


def test_public_catalog_json_routes_reject_oversized_payloads():
    client = create_app().test_client()
    for path in ('/furniture/predict', '/furniture/recommend', '/furniture/catalog/recommend'):
        response = client.post(path, json={'category': 'sofas_armchairs', 'padding': 'x' * 65536})
        assert response.status_code == 413, (path, response.status_code)


def test_bad_recommendation_parameters_are_rejected_without_catalog():
    base = {'category': 'sofas_armchairs'}
    for value in (float('nan'), float('inf'), -1, True, [], {}):
        rejects(lambda: validate_recommendation({**base, 'predicted_price_egp': value}))
    for value in (True, 1.5, 'bad', None, -1):
        rejects(lambda: validate_recommendation(base, limit=value))
        rejects(lambda: validate_recommendation(base, offset=value))
    rejects(lambda: validate_recommendation(base, sort_by=[]))
    rejects(lambda: validate_recommendation(base, sort_by='unknown'))
    assert validate_recommendation(base, 1000, 2, 'price_asc') == (100, 2, 'price_asc')
    client = OfflineClient(create_app().test_client())
    for extra in ({'limit': []}, {'offset': None}, {'predicted_price_egp': 'NaN'}, {'sort_by': 'bad'}):
        assert client.post('/furniture/recommend', json={**base, **extra}).status_code == 400


def test_missing_resource_errors_are_relative_and_explicit():
    with tempfile.TemporaryDirectory() as directory:
        rejects(lambda: require_files(Path(directory)/'missing.parquet'), ResourceUnavailable)
    if not (Path(ROOT_DIR)/'data/processed/furniture_catalog.parquet').is_file():
        client = OfflineClient(create_app().test_client())
        for route in ('/furniture/categories', '/furniture/filters?category=sofas_armchairs'):
            response = client.get(route)
            assert response.status_code == 503
            assert 'data/processed/furniture_catalog.parquet' in response.json['missing_resources']
            assert 'details' not in response.json
        for route in ('/furniture/predict', '/furniture/recommend'):
            response = client.post(route, json={'category': 'sofas_armchairs'})
            assert response.status_code == 503 and response.json['error_code'] == 'RESOURCE_MISSING'


def test_real_product_images_and_traversal():
    image_root = actual_image_root()
    image = next(image_root.rglob('*.jpg'))
    relative = 'images-us/' + image.relative_to(image_root).as_posix()
    assert find_product_image(relative) == image.resolve()
    client = OfflineClient(create_app().test_client())
    response = client.get('/furniture/images/'+relative)
    assert response.status_code == 200 and response.data == image.read_bytes()
    response.close()
    for name in ('images-us/../../.env', 'images-us/../app.py', 'images-us/%2e%2e/%2e%2e/.env',
                 'images-us/C:/Windows/x.jpg', 'images-us/no-such-product.jpg'):
        assert client.get('/furniture/images/'+name).status_code == 404


def test_strict_image_decoding():
    image = next(actual_image_root().rglob('*.jpg')).read_bytes()
    encoded = base64.b64encode(image).decode()
    valid = 'data:image/jpeg;base64,' + encoded
    assert decode_data_uri(valid, check_magic=True) == (image, 'image/jpeg')
    for value in (None, {}, [], 'data:image/png;base64,'+encoded,
                  'data:image/jpeg;base64TRAILING,'+encoded, valid+'!',
                  'data:image/jpeg;base64,%%%%'):
        assert decode_data_uri(value, check_magic=True) == (None, None)


def test_classifier_status_missing_bundle_and_original_image():
    from backend.features import style_analysis
    client = OfflineClient(create_app().test_client())
    with classifier_directory(None):
        response = client.get('/api/classify-style/status')
        assert response.status_code == 200
        assert response.json['provider'] == 'gemini' and not response.json['local_model_required']
        assert len(response.json['supported_styles']) == 8 and not response.json['inference_verified']
        image = next(actual_image_root().rglob('*.jpg')).read_bytes()
        provider = style_analysis.gemini_provider
        original = provider.create_gemini_client
        prepare = style_analysis.prepare_image
        provider.create_gemini_client = lambda *args, **kwargs: (_ for _ in ()).throw(RuntimeError())
        style_analysis.prepare_image = lambda raw: raw
        try:
            response = client.post('/api/classify-style', json={
                'image': 'data:image/jpeg;base64,'+base64.b64encode(image).decode()})
        finally:
            provider.create_gemini_client = original
            style_analysis.prepare_image = prepare
        assert response.status_code == 503, response.get_json()
        assert response.json['error_code'] == 'STYLE_ANALYSIS_UNAVAILABLE'
    with classifier_directory('models/best_style_classifier'):
        assert bundle_path() == (Path(ROOT_DIR)/'models/best_style_classifier').resolve()
    for payload in ({}, [], {'image': []}, {'image': 'bad'}):
        assert client.post('/api/classify-style', json=payload).status_code == 400


def test_incomplete_classifier_bundle_never_loads():
    with tempfile.TemporaryDirectory() as directory:
        path = Path(directory)
        # Metadata-only directory is deliberately incomplete; no weights invented.
        (path/'roeya_model_meta.json').write_text('{}', encoding='utf-8')
        rejects(lambda: validate_bundle(path), ResourceUnavailable)
        with classifier_directory(directory):
            response = OfflineClient(create_app().test_client()).get('/api/classify-style/status')
            assert not response.json['local_model_required']
            assert not response.json['inference_verified']


def test_classifier_sidecar_validation_preserves_order():
    # Metadata fixture only: no weights, model, logits or predictions invented.
    meta = {'model_key': 'siglip2', 'model_id': 'google/siglip2-base-patch16-224',
        'backend': 'transformers', 'num_classes': 19, 'image_size': 224,
        'mean': [0.5]*3, 'std': [0.5]*3,
        'id2label': {str(i): label for i, label in enumerate(CANONICAL_CLASSES)},
        'label2id': {label: i for i, label in enumerate(CANONICAL_CLASSES)},
        'class_names': list(CANONICAL_CLASSES)}
    with tempfile.TemporaryDirectory() as directory:
        path = Path(directory)
        def write(name, value):
            (path/name).write_text(json.dumps(value), encoding='utf-8')
        write('config.json', {'id2label': meta['id2label']})
        write('roeya_model_meta.json', meta)
        assert validate_metadata(path)['id2label'] == meta['id2label']
        for change in ({'std': [0, 1, 1]}, {'mean': [0.5]}, {'image_size': True},
                       {'class_names': list(reversed(CANONICAL_CLASSES))},
                       {'id2label': {'0': 'modern'}}, {'backend': 'unknown'}):
            write('roeya_model_meta.json', {**meta, **change})
            rejects(lambda: validate_metadata(path), ResourceUnavailable)
        write('roeya_model_meta.json', meta)
        write('config.json', {'id2label': {str(i): label for i, label in enumerate(reversed(CANONICAL_CLASSES))}})
        rejects(lambda: validate_metadata(path), ResourceUnavailable)
        write('config.json', {'id2label': meta['id2label']})
        for params in ({'temperature': 0}, {'temperature': float('nan')},
                       {'uncertainty_threshold': 2}, {'ood_entropy_threshold': -1}):
            write('calibration_params.json', params)
            rejects(lambda: validate_metadata(path), ResourceUnavailable)
        write('calibration_params.json', {'temperature': 1.5, 'uncertainty_threshold': 0.45})
        assert validate_metadata(path)['num_classes'] == 19
        # Explicitly mapped alternate ordering is retained when all maps agree;
        # it is never silently replaced by canonical/sorted indices.
        reordered = list(reversed(CANONICAL_CLASSES))
        alternate = {**meta, 'class_names': reordered,
            'id2label': {str(i): s for i, s in enumerate(reordered)},
            'label2id': {s: i for i, s in enumerate(reordered)}}
        write('roeya_model_meta.json', alternate)
        write('config.json', {'id2label': alternate['id2label']})
        assert validate_metadata(path)['class_names'] == reordered


def test_design_schema_and_invalid_uploads_never_call_providers():
    client = OfflineClient(create_app().test_client())
    base = {'project_type': 'residential', 'project_name': 'Validation only', 'space_type': 'living room'}
    for extra in ({'project_type': 'unsupported'}, {'project_name': ['bad']},
                  {'space_type': {}}, {'uploads': 'bad'},
                  {'uploads': {'spacePhoto': 'invalid-image'}}):
        assert client.post('/api/generate-design', json={**base, **extra}).status_code == 400
    assert validate_design_request({**base, 'area': '45 sqm', 'budget': 'mid-range'}) == []
    resolved, _ = resolve_preference_conflicts({**base, 'preferred_colors': ['Blue', 'White'],
        'colors_to_avoid': ['blue'], 'width': float('inf')})
    assert resolved['preferred_colors'] == ['White'] and 'width' not in resolved


def test_vercel_routes_include_furniture_api_before_static_fallback():
    config = json.loads((Path(ROOT_DIR)/'vercel.json').read_text())
    routes = config['routes']
    furniture = next(i for i, r in enumerate(routes) if r['src'] == '/furniture/(.*)')
    fallback = next(i for i, r in enumerate(routes) if r['src'] == '/(.*)')
    assert furniture < fallback and routes[furniture]['dest'] == '/backend/index.py'


def test_cloudflare_invalid_reference_never_falls_back_to_text_only():
    from backend.providers import cloudflare_provider as provider
    # Replace only the credential accessor with a local test fixture. The real
    # decoder/prompt/request-building code executes; network must not be reached.
    original = provider._load_config
    provider._load_config = lambda: ('test-account', 'test-token', '@cf/test-model')
    try:
        rejects(lambda: provider.generate_image({'image_generation_prompt': 'A modern living room'},
            {'uploads': {'spacePhoto': 'invalid-image'}}), provider.CfInvalidRequestError)
    finally:
        provider._load_config = original


def test_design_response_suppresses_raw_provider_exception_details():
    from backend.features.interior_design import service
    # Unit test boundary only; never represented as actual provider success.
    original_concept, original_image = service.generate_design_concept, service.generate_design_image
    service.generate_design_concept = lambda payload: {'design_brief': 'unit fixture',
        'concept_generation_status': 'fallback_used', 'gemini_error_details': 'private test detail',
        'details': 'private test detail'}
    service.generate_design_image = lambda *args: {'image_generation_status': 'failed',
        'image_generation_error': 'private test detail', 'error_type': 'CF_AUTH_ERROR'}
    try:
        response = OfflineClient(create_app().test_client()).post('/api/generate-design', json={
            'project_type': 'residential', 'project_name': 'unit test', 'space_type': 'living room'})
        assert response.status_code == 200 and not response.json['success']
        assert response.json['concept_generation_status'] == 'fallback_used'
        assert response.json['error_type'] == 'CF_AUTH_ERROR'
        assert 'private test detail' not in response.get_data(as_text=True)
    finally:
        service.generate_design_concept, service.generate_design_image = original_concept, original_image


def test_gemini_vision_timeout_uses_sdk_milliseconds():
    import sys
    from types import ModuleType, SimpleNamespace
    from backend.providers.gemini_provider import call_vision_model
    # SDK-boundary unit double only; no credential, network or vision prediction.
    fake = ModuleType('google.genai')
    fake.types = SimpleNamespace(HttpOptions=lambda **kwargs: kwargs,
        GenerateContentConfig=lambda **kwargs: kwargs,
        Part=SimpleNamespace(from_bytes=lambda **kwargs: kwargs))
    old = sys.modules.get('google.genai')
    captured = {}
    def generate(**kwargs):
        captured.update(kwargs)
        return SimpleNamespace(text='unit fixture')
    client = SimpleNamespace(models=SimpleNamespace(generate_content=generate))
    sys.modules['google.genai'] = fake
    try:
        call_vision_model(client, b'unit fixture', 'image/jpeg', 'unit fixture', timeout_sec=60)
        assert captured['config']['http_options']['timeout'] == 60000
    finally:
        if old is None:
            sys.modules.pop('google.genai', None)
        else:
            sys.modules['google.genai'] = old


def test_rate_limit_uid_storage_key_is_non_reversible_digest():
    uid = 'firebase-user-private-regression'
    stored = security.rate_limit_uid_key(uid)
    assert stored == hashlib.sha256(uid.encode()).hexdigest()
    assert uid not in stored


def test_readiness_does_not_disclose_remote_deployment_inventory():
    client = create_app().test_client()
    old = os.environ.get('ROEYA_ENABLE_LOCAL_READINESS')
    try:
        os.environ['ROEYA_ENABLE_LOCAL_READINESS'] = '1'
        local = client.get('/api/readiness')
        assert local.status_code == 200 and local.json['providers_called'] is False
        remote = client.get('/api/readiness', environ_overrides={'REMOTE_ADDR': '203.0.113.9'})
        assert remote.status_code == 404 and remote.json['error_code'] == 'NOT_FOUND'
    finally:
        if old is None:
            os.environ.pop('ROEYA_ENABLE_LOCAL_READINESS', None)
        else:
            os.environ['ROEYA_ENABLE_LOCAL_READINESS'] = old


def test_design_photo_analysis_keeps_provider_content_out_of_logs():
    from backend.features.interior_design import image_analysis
    private_note = 'private room description from test provider'
    original_call = image_analysis.call_vision_model
    original_info = image_analysis.logger.info
    messages = []
    image_analysis.call_vision_model = lambda *args: (
        f'SUMMARY: {private_note}\nNOTES: {private_note}'
    )
    image_analysis.logger.info = lambda message, *args: messages.append(
        message % args if args else message
    )
    try:
        style = image_analysis._analyze_style_reference(None, b'fixture', 'image/jpeg')
        space = image_analysis._analyze_space_photo(None, b'fixture', 'image/jpeg')
        assert style['style_summary'] == space['space_notes'] == private_note
        assert all(private_note not in message for message in messages)
    finally:
        image_analysis.call_vision_model = original_call
        image_analysis.logger.info = original_info
