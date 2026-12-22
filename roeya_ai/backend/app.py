"""ROEYA Flask application factory and entrypoint."""

from __future__ import annotations

import os
import sys

# Ensure project root is importable whether launched as `python backend/app.py`
# or via `backend.index` / WSGI.
_BACKEND_DIR = os.path.dirname(os.path.abspath(__file__))
_ROOT_DIR = os.path.dirname(_BACKEND_DIR)
if _ROOT_DIR not in sys.path:
    sys.path.insert(0, _ROOT_DIR)

from flask import Flask, request
from flask_cors import CORS

from backend.api.design_routes import design_bp
from backend.api.classification_routes import classification_bp
from backend.api.furniture_routes import furniture_bp
from backend.api.image_catalog_routes import image_catalog_bp
from backend.api.health_routes import health_bp
from backend.api.visual_search_routes import visual_search_bp
from backend.core.config import FRONTEND_DIR, load_env
from backend.core.logging import configure_logging
from backend.core.security import install_security


def create_app() -> Flask:
    """Create and configure the ROEYA Flask application."""
    load_env()
    configure_logging()

    static_folder = FRONTEND_DIR if os.path.exists(FRONTEND_DIR) else None
    application = Flask(__name__, static_folder=static_folder, static_url_path="")
    # Three <=10 MiB images encoded in JSON plus bounded design text overhead.
    application.config["MAX_CONTENT_LENGTH"] = 44 * 1024 * 1024
    small_json_endpoints = {
        "furniture.furniture_predict", "furniture.furniture_recommend",
        "image_catalog.catalog_recommend",
    }

    @application.before_request
    def limit_catalog_payload():
        if request.method == "POST" and request.endpoint in small_json_endpoints:
            # These routes accept specifications and pagination, with no media.
            request.max_content_length = 64 * 1024

    origins = [x.strip() for x in os.getenv("ROEYA_CORS_ORIGINS", "").split(",") if x.strip()]
    if "*" in origins:
        raise ValueError("ROEYA_CORS_ORIGINS must contain explicit trusted origins.")
    if origins:
        CORS(application, origins=origins, supports_credentials=False)
    install_security(application)

    from werkzeug.exceptions import HTTPException

    @application.errorhandler(HTTPException)
    def http_error(error):
        return {"error": error.name, "error_code": f"HTTP_{error.code}"}, error.code

    @application.after_request
    def normalize_error(response):
        if response.status_code >= 400 and response.is_json:
            value = response.get_json(silent=True)
            if isinstance(value, dict):
                value.setdefault("error_code", f"HTTP_{response.status_code}")
                value.setdefault("error", "The request could not be completed.")
                response.set_data(application.json.dumps(value))
        return response

    application.register_blueprint(health_bp)
    application.register_blueprint(design_bp)
    application.register_blueprint(classification_bp)
    application.register_blueprint(furniture_bp)
    application.register_blueprint(image_catalog_bp)
    application.register_blueprint(visual_search_bp)

    return application


app = create_app()


if __name__ == "__main__":
    debug = os.getenv("FLASK_DEBUG", "0") == "1"
    host = os.getenv("FLASK_HOST", "0.0.0.0")
    port = int(os.getenv("PORT", os.getenv("FLASK_PORT", "5000")))
    app.run(host=host, port=port, debug=debug)
