"""Additive image-only API. Existing price-aware contracts remain unchanged."""
from flask import Blueprint, jsonify, request
from backend.core.resources import ResourceUnavailable, unavailable_response
from backend.features.furniture import image_catalog_service as service

image_catalog_bp = Blueprint('image_catalog', __name__, url_prefix='/furniture/catalog')


def respond(operation):
    try:
        return jsonify(operation()), 200
    except ResourceUnavailable as exc:
        return unavailable_response(exc)
    except LookupError:
        return jsonify({'error': 'Unknown product_id.'}), 404
    except ValueError as exc:
        return jsonify({'error': str(exc)}), 400
    except Exception:
        return jsonify({'error': 'Image catalog unavailable. Rebuild the derived catalog/index.',
                        'error_code': 'CATALOG_UNAVAILABLE'}), 503


@image_catalog_bp.get('/status')
def catalog_status():
    return respond(service.status)


@image_catalog_bp.get('/products')
def catalog_products():
    def operation():
        if any(len(request.args.getlist(k)) != 1 for k in request.args):
            raise ValueError('Repeated parameters are unsupported.')
        payload = request.args.to_dict()
        for key in ('limit', 'offset'):
            if key in payload:
                try:
                    payload[key] = int(payload[key])
                except ValueError:
                    raise ValueError(f'{key} must be an integer.') from None
        return service.search(payload)
    return respond(operation)


@image_catalog_bp.post('/recommend')
def catalog_recommend():
    payload = request.get_json(silent=True)
    if not isinstance(payload, dict):
        return jsonify({'error': 'Request body must be a JSON object.'}), 400
    return respond(lambda: service.search(payload, recommend=True))
