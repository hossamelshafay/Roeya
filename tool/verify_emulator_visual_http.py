"""Actual HTTP inference with genuine Firebase emulator token verification only."""
import base64
import json
import os
from pathlib import Path
import sys
import tempfile
import threading
from urllib.request import Request, ProxyHandler, build_opener

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / 'roeya_ai'))


def main():
    host = os.environ.get('FIREBASE_AUTH_EMULATOR_HOST', '')
    if host.split(':')[0] not in {'127.0.0.1', 'localhost', '[::1]'}:
        raise RuntimeError('A loopback Auth emulator is required')
    project = 'demo-roaye-rules'
    os.environ['ROEYA_FIREBASE_PROJECT_ID'] = project
    import firebase_admin
    from firebase_admin import auth, credentials
    from google.auth.credentials import AnonymousCredentials

    class EmulatorCredential(credentials.Base):
        def get_credential(self):
            return AnonymousCredentials()

    admin = firebase_admin.initialize_app(EmulatorCredential(), {'projectId': project}, name='roeya-api')
    client = build_opener(ProxyHandler({}))

    def post(url, payload, token=None):
        headers = {'Content-Type': 'application/json'}
        if token:
            headers['Authorization'] = 'Bearer ' + token
        with client.open(Request(url, data=json.dumps(payload).encode(), headers=headers), timeout=120) as response:
            return response.status, json.load(response)

    account = {'email': 'visual-acceptance@example.test', 'password': 'Local-emulator-only-123!', 'returnSecureToken': True}
    endpoint = f'http://{host}/identitytoolkit.googleapis.com/v1/accounts:'
    _, signup = post(endpoint + 'signUp?key=emulator-only', account)
    uid = signup['localId']
    auth.update_user(uid, email_verified=True, app=admin)
    _, session = post(endpoint + 'signInWithPassword?key=emulator-only', account)
    from backend.app import create_app
    from backend.features.furniture.catalog_service import load_furniture_catalog
    from backend.features.furniture.product_images import find_product_image
    from werkzeug.serving import make_server
    server = None
    thread = None
    checks = []
    try:
        with tempfile.TemporaryDirectory() as runtime:
            os.environ['ROEYA_RUNTIME_DIR'] = runtime
            server = make_server('127.0.0.1', 0, create_app(), threaded=True)
            thread = threading.Thread(target=server.serve_forever, daemon=True)
            thread.start()
            origin = f'http://127.0.0.1:{server.server_port}'
            catalog = load_furniture_catalog()
            seed = catalog[catalog['ui_category_id'] == 'sofas_armchairs'].iloc[0]
            image = find_product_image(str(seed['primary_image']))
            payload = {'image_data_uri': 'data:image/jpeg;base64,' + base64.b64encode(image.read_bytes()).decode(), 'limit': 3}
            # Automatic neural class selection and explicit user override.
            for selected in (None, 'sofas_armchairs'):
                if selected:
                    payload['selected_class'] = selected
                status, result = post(origin + '/furniture/visual-search', payload, session['idToken'])
                rows = result['recommendations']
                assert status == 200 and rows and result['visual_embeddings_active']
                assert all(row['product_id'] in set(catalog['product_id']) for row in rows)
                checks.append({'check': 'authenticated_visual_http', 'status': 'PASSED', 'http_status': status,
                               'selected_class': selected, 'product_ids': [row['product_id'] for row in rows]})
            server.shutdown()
            server.server_close()
            thread.join(5)
            server = None
    finally:
        if server:
            server.shutdown()
            server.server_close()
            thread.join(5)
        auth.delete_user(uid, app=admin)
        firebase_admin.delete_app(admin)
    output = {'checks': checks, 'identity_verification': 'Firebase Admin against local Auth emulator; no verifier override',
              'production_cloud_acceptance': False, 'owned_server_stopped': not thread.is_alive(), 'paid_provider_calls': 0}
    (ROOT / 'reports/acceptance/emulator_visual_http.json').write_text(json.dumps(output, indent=2), encoding='utf-8')
    print(json.dumps(output))


if __name__ == '__main__':
    main()
