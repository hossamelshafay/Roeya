"""No provider network: real image validation and isolated Gemini response fixtures."""
import base64
import io
import json
from pathlib import Path
from types import SimpleNamespace
import unittest
from unittest.mock import Mock, patch

from PIL import Image
import httpx
from backend.app import create_app
from backend.core.config import ROOT_DIR
from backend.features import style_analysis as service
from backend.features.interior_styles import SUPPORTED_STYLES
from backend.tests.offline_client import OfflineClient
from backend.features.interior_design.schema import validate_design_request


def fixture(style='Modern', **changes):
    return dict(is_interior=True, style=style, is_uncertain=False, summary='Simple clean lines.',
                summary_ar='خطوط بسيطة وواضحة.', alternatives=[], **changes)


class GeminiStyleAnalysisTests(unittest.TestCase):
    def test_model_defaults_and_explicit_overrides(self):
        from backend.core import config
        import os
        with patch.dict(os.environ, {'GEMINI_TEXT_MODEL': '', 'GEMINI_VISION_MODEL': ''}):
            self.assertEqual(config.get_gemini_text_model(), 'gemini-3.5-flash-lite')
            self.assertEqual(config.get_gemini_vision_model(), 'gemini-3.5-flash-lite')
        with patch.dict(os.environ, {'GEMINI_TEXT_MODEL': 'explicit-text', 'GEMINI_VISION_MODEL': 'explicit-vision'}):
            self.assertEqual(config.get_gemini_text_model(), 'explicit-text')
            self.assertEqual(config.get_gemini_vision_model(), 'explicit-vision')
    @classmethod
    def setUpClass(cls):
        output = io.BytesIO()
        Image.new('RGB', (40, 30), 'white').save(output, 'JPEG')
        cls.image = output.getvalue()
        cls.payload = {'image': 'data:image/jpeg;base64,' + base64.b64encode(cls.image).decode()}

    def setUp(self):
        self.client = OfflineClient(create_app().test_client())
        self.provider = patch.object(service.gemini_provider, 'generate_vision_json_content')
        self.call = self.provider.start()
        self.addCleanup(self.provider.stop)
        self.creator = patch.object(service.gemini_provider, 'create_gemini_client', return_value=Mock())
        self.create = self.creator.start()
        self.addCleanup(self.creator.stop)
        self.call.return_value = SimpleNamespace(text=json.dumps(fixture()))

    def test_taxonomy_matches_pinned_original_frontend(self):
        original = Path(ROOT_DIR).parent / 'reports/acceptance/gemini_style_migration/frontend_index.html'
        import re
        labels = re.findall(r'data-style="([^"]+)"', original.read_text(encoding='utf-8'))
        self.assertEqual(tuple(x for x in labels if x != 'Other'), SUPPORTED_STYLES)

    def test_all_eight_styles_and_no_confidence_fields(self):
        for style in SUPPORTED_STYLES:
            self.call.return_value = SimpleNamespace(text=json.dumps(fixture(style)))
            response = self.client.post('/api/classify-style', json=self.payload)
            self.assertEqual(response.status_code, 200)
            self.assertEqual(response.json['style'], style)
            self.assertEqual(response.json['status'], 'classified')
            self.assertFalse({'confidence', 'top1_confidence', 'calibrated', 'probability'} & response.json.keys())

    def test_unsupported_and_uncertain_are_explicit(self):
        for data, status in (({**fixture(), 'style': None, 'is_interior': False, 'is_uncertain': True}, 'unsupported'),
                             ({**fixture(), 'is_uncertain': True, 'alternatives': ['Coastal']}, 'uncertain')):
            self.call.return_value = SimpleNamespace(text=json.dumps(data))
            response = self.client.post('/api/classify-style', json=self.payload)
            self.assertEqual(response.status_code, 200)
            self.assertEqual(response.json['status'], status)

    def test_invalid_structured_responses_fail_without_fallback(self):
        cases = ['not JSON', '', '{}', '```json\n{}\n```', '{"style":"Modern","style":"Coastal"}']
        for change in ({'style': 'Japandi'}, {'style': []}, {'confidence': .99},
                       {'is_uncertain': 'false'}, {'summary_ar': ''}, {'alternatives': ['Modern']},
                       {'alternatives': ['Coastal', 'Coastal']}, {'is_interior': False},
                       {'style': None}, {'summary': 'x' * 1001}):
            cases.append(json.dumps({**fixture(), **change}))
        for text in cases:
            self.call.return_value = SimpleNamespace(text=text)
            response = self.client.post('/api/classify-style', json=self.payload)
            self.assertEqual(response.status_code, 502, text)
            self.assertEqual(response.json['error_code'], 'STYLE_ANALYSIS_INVALID_RESPONSE')

    def test_provider_errors_and_timeout_are_sanitized(self):
        class ProviderError(Exception):
            def __init__(self, code):
                self.code = code
                super().__init__('private-provider-body')
        for error, status, code in ((TimeoutError(), 504, 'STYLE_ANALYSIS_TIMEOUT'),
            (httpx.ReadTimeout('secret'), 504, 'STYLE_ANALYSIS_TIMEOUT'),
            (ProviderError(429), 429, 'STYLE_ANALYSIS_QUOTA'),
            (ProviderError(403), 503, 'STYLE_ANALYSIS_UNAVAILABLE'),
            (ProviderError(404), 503, 'STYLE_ANALYSIS_UNAVAILABLE'),
            (ProviderError(500), 502, 'STYLE_ANALYSIS_FAILED')):
            self.call.side_effect = error
            response = self.client.post('/api/classify-style', json=self.payload)
            self.assertEqual(response.status_code, status)
            self.assertEqual(response.json['error_code'], code)
            self.assertNotIn('private-provider-body', json.dumps(response.json))
        self.call.assert_called()

    def test_missing_configuration_returns_unavailable(self):
        self.create.side_effect = RuntimeError('secret config')
        response = self.client.post('/api/classify-style', json=self.payload)
        self.assertEqual(response.status_code, 503)
        self.assertEqual(response.json['error_code'], 'STYLE_ANALYSIS_UNAVAILABLE')

    def test_authentication_and_invalid_images_prevent_provider_calls(self):
        response = create_app().test_client().post('/api/classify-style', json=self.payload)
        self.assertEqual(response.status_code, 401)
        for payload in ({}, [], {'image': 'bad'}, {'image': 2},
                        {'image': 'data:image/jpeg;base64,' + base64.b64encode(b'\xff\xd8invalid').decode()}):
            self.assertEqual(self.client.post('/api/classify-style', json=payload).status_code, 400)
        self.call.assert_not_called()
        self.create.assert_not_called()

    def test_status_needs_no_local_weights_or_provider_call(self):
        response = self.client.get('/api/classify-style/status')
        self.assertEqual(response.json['supported_styles'], list(SUPPORTED_STYLES))
        self.assertFalse(response.json['local_model_required'])
        self.client.get('/api/readiness')
        self.call.assert_not_called()

    def test_provider_receives_real_multimodal_schema_and_bounded_timeout(self):
        self.provider.stop()
        from backend.providers.gemini_provider import generate_vision_json_content
        # Call original provider function, replacing only its network-facing SDK client.
        client = Mock()
        with patch('backend.providers.gemini_provider.get_gemini_vision_model', return_value='configured-model'):
            generate_vision_json_content(client, self.image, 'image/jpeg', 'prompt', service.SCHEMA)
        args = client.models.generate_content.call_args.kwargs
        self.assertEqual(args['model'], 'configured-model')
        self.assertEqual(args['contents'][0].inline_data.data, self.image)
        config = args['config']
        self.assertEqual(config.response_mime_type, 'application/json')
        self.assertEqual(config.response_json_schema, service.SCHEMA)
        self.assertEqual(config.http_options.timeout, 60_000)
        self.assertEqual(config.http_options.api_version, 'v1beta')
        self.assertEqual(config.http_options.retry_options.attempts, 1)

    def test_design_validation_uses_eight_styles_and_preserves_custom(self):
        base = dict(project_type='residential', project_name='Room', space_type='Bedroom')
        for style in SUPPORTED_STYLES:
            self.assertEqual(validate_design_request({**base, 'interior_style': style}), [])
        self.assertTrue(validate_design_request({**base, 'interior_style': 'Japandi'}))
        self.assertEqual(validate_design_request({**base, 'custom_style': 'Japandi'}), [])

    def test_actual_sdk_serialization_without_network(self):
        self.provider.stop()
        from google import genai
        from google.genai import types
        client = genai.Client(api_key='offline-test-only')
        self.addCleanup(client.close)
        transport = Mock(return_value=types.HttpResponse(headers={}, body=json.dumps({
            'candidates': [{'content': {'role': 'model', 'parts': [{'text': json.dumps(fixture())}]},
                            'finishReason': 'STOP'}]})))
        with patch.object(client._api_client, 'request', transport):
            response = service.gemini_provider.generate_vision_json_content(
                client, self.image, 'image/jpeg', service.PROMPT, service.SCHEMA)
        self.assertEqual(json.loads(response.text)['style'], 'Modern')
        self.assertEqual(transport.call_count, 1)
        request = client._api_client._build_request(*transport.call_args.args)
        self.assertIn('/v1beta/models/', request.url)
