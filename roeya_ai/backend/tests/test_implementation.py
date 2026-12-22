"""Offline security and HTTP regressions; fake verification exists only in tests."""
from contextlib import contextmanager
import base64
import os
import json
from pathlib import Path
import tempfile

from backend.app import create_app
from backend.core import security
from backend.core.config import ROOT_DIR
from backend.tests.offline_client import OfflineClient
from backend.features.furniture.dataset_integrity import read_source_records


@contextmanager
def replace(module, name, value):
    old = getattr(module, name)
    setattr(module, name, value)
    try:
        yield
    finally:
        setattr(module, name, old)


def test_cost_routes_require_authentication_before_any_inference():
    client = create_app().test_client()
    for path in security.COST_PATHS:
        response = client.post(path, json={})
        assert response.status_code == 401 and response.json['error_code'] == 'AUTH_REQUIRED'
        assert client.post(path, headers={'Authorization': 'Bearer ' + 'x'*9000}, json={}).status_code == 401


def test_clock_offset_requires_full_reverification_before_dispatch():
    from firebase_admin import auth
    from unittest.mock import patch
    client = create_app().test_client()
    with patch.object(security, 'firebase_app', return_value='test'), \
            patch.object(security.time, 'sleep') as sleep, \
            patch.object(auth, 'verify_id_token') as verify:
        verify.side_effect = [
            auth.InvalidIdTokenError('Token used too early, 1700000000 < 1700000004.'),
            auth.RevokedIdTokenError('Revoked'),
        ]
        response = client.post('/api/generate-design', headers={'Authorization': 'Bearer unit'}, json={})
        assert response.status_code == 401
        sleep.assert_called_once_with(4)
        assert verify.call_count == 2
        for call in verify.call_args_list:
            assert call.kwargs == {'app': 'test', 'check_revoked': True}
        verify.side_effect = auth.InvalidIdTokenError('Token used too early, 1700000000 < 1700000090.')
        assert client.post('/api/generate-design', headers={'Authorization': 'Bearer unit'}, json={}).status_code == 401
        sleep.assert_called_once()


def test_original_source_identities_and_protected_model_schema():
    rows = read_source_records(Path(ROOT_DIR)/'data/products-us.jsonl')
    assert len(rows) == 30511
    assert sum(row['product_id'].startswith('0') for row in rows) == 3082
    schema = json.loads((Path(ROOT_DIR)/'models/furniture_price_prediction_ui/input_schema.json').read_text())
    features = schema.get('all_features') or schema.get('features')
    assert len(features) == 28 and len(set(features)) == 28
    assert len(list((Path(ROOT_DIR)/'dataset').glob('*.jpg'))) == 28899


def test_logging_redacts_credentials_without_printing_raw_provider_errors():
    import logging
    from backend.core.logging import SecretFilter
    previous = os.environ.get('GEMINI_API_KEY')
    try:
        os.environ['GEMINI_API_KEY'] = 'isolated-test-secret-12345'
        record = logging.LogRecord('unit', logging.ERROR, '', 0, 'Provider %s', ('isolated-test-secret-12345',), None)
        assert SecretFilter().filter(record)
        assert 'isolated-test-secret-12345' not in record.getMessage()
        assert '[REDACTED]' in record.getMessage()
    finally:
        if previous is None:
            os.environ.pop('GEMINI_API_KEY', None)
        else:
            os.environ['GEMINI_API_KEY'] = previous


def test_invalid_expired_tokens_and_unavailable_verifier():
    def invalid(token):
        raise ValueError('private-verifier-detail')
    def unavailable(token):
        raise security.AuthUnavailable()
    client = create_app().test_client()
    for verifier, status in ((invalid, 401), (unavailable, 503)):
        with replace(security, 'verify_firebase_token', verifier):
            response = client.post('/api/generate-design', headers={'Authorization': 'Bearer unit'}, json={})
            assert response.status_code == status
            assert 'private-verifier-detail' not in response.get_data(as_text=True)


def test_verified_claims_and_request_limits_are_enforced():
    client = create_app().test_client()
    with replace(security, 'verify_firebase_token', lambda token: {'uid': 'unit', 'email_verified': False}):
        assert client.post('/api/generate-design', headers={'Authorization': 'Bearer unit'}, json={}).status_code == 403
    with replace(security, 'verify_firebase_token', lambda token: {'uid': 'unit', 'email_verified': True}):
        with replace(security, 'reserve_request', lambda uid, path: False):
            response = client.post('/api/generate-design', headers={'Authorization': 'Bearer unit'}, json={})
            assert response.status_code == 429 and response.headers['Retry-After'] == '60'


def test_persistent_limit_is_isolated_by_owner_and_route():
    import sqlite3  # Missing compiled runtime is reported as BLOCKED by the runner.
    old = os.environ.get('ROEYA_RUNTIME_DIR')
    try:
        with tempfile.TemporaryDirectory() as directory:
            os.environ['ROEYA_RUNTIME_DIR'] = directory
            for _ in range(5):
                assert security.reserve_request('alice', '/api/generate-design')
            assert not security.reserve_request('alice', '/api/generate-design')
            assert security.reserve_request('bob', '/api/generate-design')
            assert security.reserve_request('alice', '/api/classify-style')
            database = Path(directory) / 'request_limits.sqlite3'
            assert b'alice' not in database.read_bytes()
    finally:
        if old is None:
            os.environ.pop('ROEYA_RUNTIME_DIR', None)
        else:
            os.environ['ROEYA_RUNTIME_DIR'] = old


def test_readiness_is_local_and_does_not_claim_inference():
    client = create_app().test_client()
    previous = os.environ.pop('ROEYA_ENABLE_LOCAL_READINESS', None)
    try:
        assert client.get('/api/readiness').status_code == 404
        os.environ['ROEYA_ENABLE_LOCAL_READINESS'] = '1'
        response = client.get('/api/readiness')
    finally:
        if previous is None:
            os.environ.pop('ROEYA_ENABLE_LOCAL_READINESS', None)
        else:
            os.environ['ROEYA_ENABLE_LOCAL_READINESS'] = previous
    assert response.status_code == 200 and response.json['providers_called'] is False
    for value in response.json['features'].values():
        assert value.get('inference_verified', False) is False


def test_total_design_failure_is_not_a_successful_http_response():
    from backend.api import design_routes
    with replace(design_routes, 'generate_interior_design', lambda payload: {
            'concept_generation_ok': False, 'image_generation_ok': False, 'error_type': 'CF_TRANSIENT'}):
        response = OfflineClient(create_app().test_client()).post('/api/generate-design', json={})
        assert response.status_code == 502 and response.json['error_code'] == 'CF_TRANSIENT'


def test_visual_upload_validation_and_honest_missing_artifacts():
    client = OfflineClient(create_app().test_client())
    for value in ({}, [], {'image_data_uri': 'bad'}, {'image_data_uri': 4}):
        assert client.post('/furniture/visual-search', json=value).status_code == 400
    image = next((Path(ROOT_DIR)/'dataset').glob('*.jpg')).read_bytes()
    data = {'image_data_uri': 'data:image/jpeg;base64,' + base64.b64encode(image).decode()}
    for extra in ({'limit': True}, {'offset': -1}, {'limit': 51}, {'selected_class': []}):
        assert client.post('/furniture/visual-search', json={**data, **extra}).status_code == 400
    status = client.get('/furniture/visual-search/status').json
    if not status['artifacts_present']:
        response = client.post('/furniture/visual-search', json=data)
        assert response.status_code == 503 and response.json['error_code'] == 'VISUAL_SEARCH_UNAVAILABLE'
        assert not response.json.get('recommendations')


def test_errors_are_json_and_cors_denies_unconfigured_origins():
    client = create_app().test_client()
    response = client.get('/furniture/products/no-such-id', headers={'Origin': 'https://untrusted.example'})
    assert 'Access-Control-Allow-Origin' not in response.headers
    assert client.post('/api/health').status_code == 405
    assert client.get('/not-a-real-api-path').is_json
    assert client.get('/furniture/products/invalid%20id').status_code == 400
