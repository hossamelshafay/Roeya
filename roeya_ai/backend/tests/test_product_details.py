"""Isolated contract fixtures plus actual dataset image retrieval; no network."""
from pathlib import Path
from backend.app import create_app
from backend.core.config import ROOT_DIR
from backend.features.furniture import product_details_service as service
from backend.tests.test_implementation import replace


def records():
    image = next((Path(ROOT_DIR)/'dataset').glob('*.jpg')).name
    first = {'product_id': '00123456', 'clean_title': 'UNIT chair, blue, 10"',
             'top_category': 'Tables & chairs', 'sub_category': 'Chairs',
             'price_egp': 1234.5, 'primary_image': 'images-us/'+image,
             'description': 'Fixture description', 'materials_text': None,
             'source_url': 'https://example.test/00123456', 'source': {
                 'good_to_know': ['Fixture information'], 'care_instructions': [],
                 'materials': [], 'image_urls': ['images-us/'+image, 'images-us/no-file.jpg'],
                 'category_tree': ['Products', 'Tables & chairs', 'Chairs', 'Dining chairs']}}
    other = {**first, 'product_id': '00123457', 'clean_title': 'UNIT chair, red, 10"', 'price_egp': 1000}
    return {first['product_id']: first, other['product_id']: other}, {('UNIT chair', 'Tables & chairs', 'Chairs'): ['00123456','00123457']}


def test_details_preserve_ids_selected_variant_prices_and_local_gallery():
    with replace(service, 'load_detail_records', records), replace(service, 'category_id', lambda row: 'tables_chairs'):
        response = create_app().test_client().get('/furniture/products/00123456')
        assert response.status_code == 200
        result = response.json
        assert result['selected_product_id'] == '00123456' and result['variant_count'] == 2
        selected = result['selected_variant']
        assert selected['price_egp'] == 1234.5 and selected['currency'] == 'EGP'
        assert selected['materials_text'] == '' and selected['care_instructions'] == ''
        assert selected['good_to_know'] == 'Fixture information'
        assert selected['dimensions_display'] == '10"'
        assert len(selected['images']) == 1
        image = create_app().test_client().get(selected['images'][0])
        assert image.status_code == 200 and image.mimetype == 'image/jpeg'
        image.close()
        assert result['variants'][0]['product_id'] == '00123457'


def test_details_missing_and_invalid_ids_have_distinct_statuses():
    with replace(service, 'load_detail_records', records):
        client = create_app().test_client()
        assert client.get('/furniture/products/123456').status_code == 404
        assert client.get('/furniture/products/invalid%20id').status_code == 400
