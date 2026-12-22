"""Cached, persistent image-only catalog and honest local similarity retrieval."""
from functools import lru_cache
import hashlib
import json
import math
from pathlib import Path
import re
from urllib.parse import quote

from backend.core.config import ROOT_DIR
from backend.core.resources import ResourceUnavailable, require_files

DIRECTORY = Path(ROOT_DIR) / 'data/processed/image_catalog'


@lru_cache(maxsize=2)
def _load(directory: str, catalog_stamp: int, visual_stamp: int):
    root = Path(directory)
    catalog = json.loads((root/'catalog.json').read_text(encoding='utf-8'))
    products = {p['product_id']: p for p in catalog['products']}
    vectors = {}
    if visual_stamp:
        with (root/'visual.jsonl').open(encoding='utf-8-sig') as stream:
            header = json.loads(next(stream))
            expected = hashlib.sha256((root/'manifest.tsv').read_bytes()).hexdigest()
            if header.get('manifest_sha256') != expected:
                raise ResourceUnavailable('VISUAL_INDEX_STALE', ['data/processed/image_catalog/visual.jsonl'])
            for line in stream:
                row = json.loads(line)
                vector = row['vector']
                if len(vector) != 73 or not all(isinstance(x, (float, int)) and math.isfinite(x) for x in vector):
                    raise ValueError('Invalid visual descriptor.')
                if row['product_id'] in products:
                    vectors[row['product_id']] = tuple(vector)
    tokens = {key: frozenset(re.findall(r'[a-z0-9]+', p['clean_title'])) for key,p in products.items()}
    return catalog, products, vectors, tokens


def load_catalog():
    require_files(DIRECTORY/'catalog.json')
    visual = DIRECTORY/'visual.jsonl'
    return _load(str(DIRECTORY), (DIRECTORY/'catalog.json').stat().st_mtime_ns,
                 visual.stat().st_mtime_ns if visual.is_file() else 0)


def status():
    catalog, products, vectors, _ = load_catalog()
    return {'available': True, 'metadata_source': 'image_filenames',
            'stats': catalog['stats'], 'visual_indexed_products': len(vectors),
            'methods': ['filename_token_jaccard'] + (['rgb_grid_histogram_cosine', 'filename_visual_hybrid'] if vectors else []),
            'available_category_filters': [], 'prices_available': False,
            'limitations': ['Slug groups are not verified IKEA article identities.',
                            'Visual scores measure appearance, not semantic relevance or confidence.']}


def product_response(product: dict) -> dict:
    # These paths use the same existing safe image route and work with Dio base URLs.
    return {**product, 'name': product['clean_title'],
            'image_url': '/furniture/images/' + quote(product['primary_image']),
            'local_image_urls': ['/furniture/images/' + quote(p) for p in product['image_urls']]}


def _integer(payload, key, default, maximum):
    value = payload.get(key, default)
    if type(value) is not int or not 0 <= value <= maximum or (key == 'limit' and value == 0):
        raise ValueError(f'{key} must be an integer between {1 if key == "limit" else 0} and {maximum}.')
    return value


def search(payload: dict, recommend=False):
    allowed = {'query', 'product_id', 'method', 'limit', 'offset'}
    if set(payload) - allowed:
        raise ValueError('Unsupported filters. Category, material and price metadata are unavailable.')
    limit = _integer(payload, 'limit', 12, 100)
    offset = _integer(payload, 'offset', 0, 1000000)
    query = payload.get('query', '')
    seed = payload.get('product_id')
    method = payload.get('method', 'hybrid' if seed else 'text')
    if not isinstance(query, str) or len(query) > 200:
        raise ValueError('query must be text of at most 200 characters.')
    if seed is not None and (not isinstance(seed, str) or len(seed) > 100):
        raise ValueError('product_id must be text.')
    if method not in ('text', 'visual', 'hybrid'):
        raise ValueError('method must be text, visual or hybrid.')
    if recommend and not seed and not query.strip():
        raise ValueError('Recommendations require product_id or query.')
    _, products, vectors, tokens = load_catalog()
    if seed is not None and seed not in products:
        raise LookupError('Unknown product_id.')
    if method in ('visual', 'hybrid') and not seed:
        raise ValueError('Visual/hybrid recommendations require product_id.')
    if method in ('visual', 'hybrid') and seed not in vectors:
        raise ResourceUnavailable('VISUAL_DESCRIPTOR_UNAVAILABLE', ['data/processed/image_catalog/visual.jsonl'])
    terms = frozenset(re.findall(r'[a-z0-9]+', query.lower()))
    if query.strip() and not terms:
        raise ValueError('query must contain searchable filename tokens.')
    if recommend and not seed and not terms:
        raise ValueError('query must contain searchable filename tokens.')
    if method == 'text' and not terms and seed:
        terms = tokens[seed]
    similarity_terms = tokens[seed] if method == 'hybrid' else terms
    ranked = []
    for key, product in products.items():
        if key == seed:
            continue
        if terms and not terms.intersection(tokens[key]):
            continue
        if method == 'hybrid' and not similarity_terms.intersection(tokens[key]):
            continue
        if method in ('visual', 'hybrid'):
            if key not in vectors:
                continue
            score = min(1.0, max(0.0, sum(a*b for a,b in zip(vectors[seed], vectors[key]))))
            if method == 'hybrid':
                lexical = len(similarity_terms & tokens[key]) / len(similarity_terms | tokens[key])
                score = 0.75 * lexical + 0.25 * score
        else:
            score = len(terms & tokens[key]) / len(terms | tokens[key]) if terms else 0.0
        ranked.append((score, key))
    ranked.sort(key=lambda pair: (-pair[0], pair[1]))
    page = [{**product_response(products[key]), 'similarity_score': round(score, 6)}
            for score,key in ranked[offset:offset+limit]]
    return {'products': page, 'recommendations': page if recommend else [],
            'total': len(ranked), 'offset': offset, 'limit': limit,
            'has_more': offset+len(page) < len(ranked),
            'method': {'visual': 'rgb_grid_histogram_cosine', 'text': 'filename_token_jaccard',
                       'hybrid': 'filename_visual_hybrid'}[method],
            'metadata_source': 'image_filenames', 'prices_available': False}
