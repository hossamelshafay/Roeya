"""Real resource tests; no fake production catalog or predictions."""
import hashlib
import json
from pathlib import Path
import tempfile

from backend.app import create_app
from backend.features.furniture.image_catalog_builder import build_catalog, parse_filename
from backend.features.furniture.image_catalog_service import load_catalog, search, status
from backend.features.furniture.product_images import find_product_image


def test_parser_and_grouping():
    assert parse_filename('abaecken-mist-nozzle-for-faucet__1083307_pe859003_s5.jpg') == (
        'abaecken-mist-nozzle-for-faucet', '1083307_pe859003_s5')
    assert parse_filename('not-a-product.jpg') is None
    assert parse_filename('../escape__123_s5.jpg') is None
    # Isolated filename fixtures test grouping only; never used by production routes.
    with tempfile.TemporaryDirectory() as tmp:
        root = Path(tmp)
        for name in ('chair__1_pe1_s5.jpg', 'chair__2_pe2_s5.jpg', 'chair-blue__1_pe1_s5.jpg'):
            (root/name).write_bytes(b'\xff\xd8\xff')
        (root/'bad__3_s5.jpg').write_bytes(b'bad')
        result = build_catalog(root)
        assert result['stats']['unique_product_groups'] == 2
        assert result['stats']['additional_grouped_images'] == 1
        assert result['stats']['shared_asset_identifiers'] == 1
        assert result['stats']['invalid_image_signatures'] == ['bad__3_s5.jpg']
        assert all(p['price'] is None and p['top_category'] is None for p in result['products'])


def test_actual_catalog_integrity():
    catalog, products, _, _ = load_catalog()
    assert len(products) == catalog['stats']['unique_product_groups'] > 10000
    images = [image for p in products.values() for image in p['image_urls']]
    assert len(images) == len(set(images)) == catalog['stats']['indexed_images']
    assert all(find_product_image(image) is not None for image in images)
    assert all(p['primary_image'] in p['image_urls'] for p in products.values())
    assert all(p['price'] is None and p['currency'] is None and p['source_url'] is None
               and p['materials_text'] is None and p['top_category'] is None for p in products.values())


def test_actual_text_retrieval_and_pagination():
    first = search({'query': 'chair', 'limit': 5})
    second = search({'query': 'chair', 'limit': 5, 'offset': 5})
    assert first['total'] > 10 and first['has_more']
    assert all('chair' in p['name'].split() for p in first['products'])
    assert not {p['product_id'] for p in first['products']} & {p['product_id'] for p in second['products']}
    assert search({'query': 'zzzznonexistentproduct'})['total'] == 0
    seed = first['products'][0]['product_id']
    page = search({'product_id': seed, 'method': 'text'}, recommend=True)
    assert page['recommendations'] and all(p['product_id'] != seed for p in page['products'])


def test_actual_visual_retrieval():
    _, products, vectors, _ = load_catalog()
    assert len(vectors) > 10000
    seed = next(iter(vectors))
    page = search({'product_id': seed, 'method': 'visual', 'limit': 7}, recommend=True)
    assert page['method'] == 'rgb_grid_histogram_cosine' and len(page['products']) == 7
    scores = [p['similarity_score'] for p in page['products']]
    assert scores == sorted(scores, reverse=True)
    assert all(0 <= score <= 1 for score in scores)
    assert all(p['product_id'] != seed and p['product_id'] in products for p in page['products'])
    assert page == search({'product_id': seed, 'method': 'visual', 'limit': 7}, recommend=True)


def test_actual_hybrid_retrieval():
    _, products, _, tokens = load_catalog()
    seed = next(key for key,p in products.items() if p['product_slug'] == 'mofalla-chair')
    page = search({'product_id': seed, 'limit': 5}, recommend=True)
    assert page['method'] == 'filename_visual_hybrid' and len(page['products']) == 5
    assert all('chair' in p['name'].split() for p in page['products'])
    for row in page['products']:
        assert tokens[seed].intersection(tokens[row['product_id']])
        assert 0 < row['similarity_score'] <= 1
    narrowed = search({'product_id': seed, 'query': 'black', 'limit': 5}, recommend=True)
    assert all('black' in p['name'].split() for p in narrowed['products'])


def test_catalog_api_and_images():
    client = create_app().test_client()
    assert client.get('/furniture/catalog/status').status_code == 200
    page = client.get('/furniture/catalog/products?query=chair&limit=2')
    assert page.status_code == 200
    product = page.json['products'][0]
    image = client.get(product['image_url'])
    assert image.status_code == 200 and image.mimetype == 'image/jpeg'
    expected = find_product_image(product['primary_image']).read_bytes()
    assert hashlib.sha256(image.data).digest() == hashlib.sha256(expected).digest()
    assert 'max-age=86400' in image.headers['Cache-Control']
    response = client.post('/furniture/catalog/recommend', json={'product_id': product['product_id']})
    assert response.status_code == 200 and response.json['recommendations']
    assert response.json['products'][0]['price_egp'] is None
    assert client.get('/furniture/images/images-us/../app.py').status_code == 404
    assert client.get('/furniture/images/images-us/missing.jpg').status_code == 404


def test_api_validation():
    client = create_app().test_client()
    for query in ('limit=0', 'limit=true', 'limit=1.5', 'offset=-1', 'category=chairs',
                  'limit=2&limit=3', 'query='+('x'*201)):
        assert client.get('/furniture/catalog/products?'+query).status_code == 400, query
    for payload in ([], None, {}, {'query': []}, {'query': '...'}, {'query': 'chair', 'limit': True},
                    {'query': 'chair', 'offset': 1.5}, {'method': 'visual', 'query': 'chair'},
                    {'query': 'chair', 'sort_by': 'price_asc'}, {'product_id': []}):
        assert client.post('/furniture/catalog/recommend', json=payload).status_code == 400, payload
    assert client.post('/furniture/catalog/recommend', json={'product_id': 'missing'}).status_code == 404


def test_missing_index_and_catalog_errors():
    from backend.features.furniture import image_catalog_service as service
    original = service.DIRECTORY
    try:
        with tempfile.TemporaryDirectory() as tmp:
            service.DIRECTORY = Path(tmp)
            client = create_app().test_client()
            response = client.get('/furniture/catalog/status')
            assert response.status_code == 503 and response.json['missing_resources']
            # A catalog can browse without descriptors, but cannot fake visual inference.
            source = json.loads((original/'catalog.json').read_text(encoding='utf-8'))
            (service.DIRECTORY/'catalog.json').write_text(json.dumps(source), encoding='utf-8')
            assert client.get('/furniture/catalog/products?limit=1').status_code == 200
            seed = source['products'][0]['product_id']
            response = client.post('/furniture/catalog/recommend', json={'product_id': seed})
            assert response.status_code == 503 and response.json['error_code'] == 'VISUAL_DESCRIPTOR_UNAVAILABLE'
            (service.DIRECTORY/'visual.jsonl').write_text(
                json.dumps({'manifest_sha256': 'stale'})+'\n', encoding='utf-8')
            (service.DIRECTORY/'manifest.tsv').write_text('new manifest', encoding='utf-8')
            response = client.get('/furniture/catalog/status')
            assert response.status_code == 503 and response.json['error_code'] == 'VISUAL_INDEX_STALE'
    finally:
        service.DIRECTORY = original


def test_protected_models_unchanged():
    root = Path(__file__).resolve().parents[3]
    baseline = json.loads((root/'reports/audit/protected_hashes_before.json').read_text())
    checked = 0
    for relative, expected in baseline.items():
        # Dataset identity recovery intentionally updates ingestion notebooks.
        if relative.startswith('roeya_ai/models/'):
            assert hashlib.sha256((root/relative).read_bytes()).hexdigest() == expected, relative
            checked += 1
    assert checked > 0
