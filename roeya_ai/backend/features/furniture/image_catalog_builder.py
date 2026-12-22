"""Lossless filename inventory. No prices, categories or article IDs are inferred."""
from __future__ import annotations

from collections import Counter, defaultdict
import hashlib
import json
from pathlib import Path
import re

PATTERN = re.compile(r"^(?P<slug>.+)__(?P<asset>\d+_[^/]+)\.(?:jpg|jpeg)$", re.I)
UNKNOWN = ("top_category", "sub_category", "leaf_category", "materials_text",
           "description", "price", "currency", "price_egp", "source_url")


def parse_filename(name: str) -> tuple[str, str] | None:
    match = PATTERN.fullmatch(name)
    if not match or not re.fullmatch(r"[a-z0-9][a-z0-9_-]*", match['slug'], re.I):
        return None
    return match['slug'].lower(), match['asset'].lower()


def build_catalog(image_dir: Path) -> dict:
    groups = defaultdict(list)
    assets = defaultdict(set)
    rejected = []
    invalid = []
    count = 0
    for path in sorted(image_dir.iterdir(), key=lambda p: p.name.lower()):
        if not path.is_file() or path.suffix.lower() not in {'.jpg', '.jpeg'}:
            continue
        count += 1
        parsed = parse_filename(path.name)
        if parsed is None:
            rejected.append(path.name)
            continue
        # Cheap signature check here; the visual-index builder fully decodes primaries.
        with path.open('rb') as stream:
            valid = stream.read(3) == b'\xff\xd8\xff'
        if not valid or path.is_symlink():
            invalid.append(path.name)
            continue
        slug, asset = parsed
        groups[slug].append('images-us/' + path.name)
        assets[asset].add(slug)
    products = []
    for slug, images in sorted(groups.items()):
        products.append({
            'product_id': 'img_' + hashlib.sha256(slug.encode()).hexdigest()[:24],
            'product_slug': slug, 'clean_title': slug.replace('-', ' '),
            **dict.fromkeys(UNKNOWN), 'primary_image': images[0], 'image_urls': images,
            'metadata_source': 'image_filename', 'metadata_complete': False,
            'identity_basis': 'exact_filename_slug_not_verified_article_id',
        })
    sizes = Counter(len(p['image_urls']) for p in products)
    return {'schema_version': 1, 'source': 'image_filenames', 'products': products,
            'stats': {'total_images': count, 'indexed_images': sum(k*v for k,v in sizes.items()),
                      'unique_product_groups': len(products),
                      'multi_image_groups': sum(v for k,v in sizes.items() if k > 1),
                      'images_in_multi_image_groups': sum(k*v for k,v in sizes.items() if k > 1),
                      'additional_grouped_images': sum((k-1)*v for k,v in sizes.items()),
                      'products_with_incomplete_metadata': len(products),
                      'shared_asset_identifiers': sum(len(v) > 1 for v in assets.values()),
                      'rejected_filenames': rejected, 'invalid_image_signatures': invalid}}


def save_catalog(catalog: dict, destination: Path) -> None:
    """Atomic derived-artifact write; never writes into the source image directory."""
    destination.parent.mkdir(parents=True, exist_ok=True)
    temporary = destination.with_suffix('.tmp')
    temporary.write_text(json.dumps(catalog, ensure_ascii=False, separators=(',', ':')), encoding='utf-8')
    temporary.replace(destination)
