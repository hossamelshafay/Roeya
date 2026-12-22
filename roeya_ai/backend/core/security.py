"""Fail-closed Firebase verification and persistent cost-bearing request limits."""
from functools import lru_cache
from contextlib import closing
import hashlib
import os
import re
from pathlib import Path
import time
from flask import g, jsonify, request

from backend.core.config import ROOT_DIR

COST_PATHS = {"/api/generate-design", "/api/classify-style", "/furniture/visual-search"}


class AuthUnavailable(RuntimeError):
    pass


class RateLimitUnavailable(RuntimeError):
    pass


def rate_limit_uid_key(uid):
    """Return the non-reversible storage key used for a Firebase UID."""
    return hashlib.sha256(uid.encode("utf-8")).hexdigest()


@lru_cache(maxsize=1)
def firebase_app():
    try:
        import firebase_admin
        from firebase_admin import credentials
        project = os.getenv("ROEYA_FIREBASE_PROJECT_ID", "roeya-4a870")
        try:
            return firebase_admin.get_app("roeya-api")
        except ValueError:
            credential = credentials.ApplicationDefault()
            credential.get_credential()
            return firebase_admin.initialize_app(credential,
                {"projectId": project}, name="roeya-api")
    except Exception as exc:
        raise AuthUnavailable() from exc


def verify_firebase_token(token):
    app = firebase_app()
    from firebase_admin import auth
    from firebase_admin.exceptions import FirebaseError
    try:
        try:
            return auth.verify_id_token(token, app=app, check_revoked=True)
        except auth.InvalidIdTokenError as exc:
            # Google verifies the signature before checking iat. Wait only for
            # a small positive clock offset, never extend token expiry.
            match = re.match(r"Token used too early, (\d{10}) < (\d{10})\.", str(exc))
            if not match:
                raise
            delay = int(match[2]) - int(match[1])
            if not 1 <= delay <= 8:
                raise
            time.sleep(delay)
            return auth.verify_id_token(token, app=app, check_revoked=True)
    except (auth.InvalidIdTokenError, auth.UserDisabledError, auth.UserNotFoundError):
        raise
    except FirebaseError as exc:
        raise AuthUnavailable() from exc


def reserve_request(uid, path):
    """Atomic across local workers; limits survive restarts. No raw tokens stored."""
    try:
        import sqlite3
    except ImportError as exc:
        raise RateLimitUnavailable() from exc
    directory = Path(os.getenv("ROEYA_RUNTIME_DIR", "").strip() or str(Path(ROOT_DIR) / "runtime"))
    directory.mkdir(parents=True, exist_ok=True)
    # Runtime volumes can be readable by other local accounts. Persist only a
    # one-way digest instead of the Firebase UID in the rate table.
    uid_key = rate_limit_uid_key(uid)
    now = time.time()
    with closing(sqlite3.connect(directory / "request_limits.sqlite3", timeout=5)) as db, db:
        db.execute("CREATE TABLE IF NOT EXISTS requests (uid TEXT, route TEXT, at REAL)")
        db.execute("CREATE INDEX IF NOT EXISTS request_user_time ON requests(uid,at)")
        db.execute("BEGIN IMMEDIATE")
        db.execute("DELETE FROM requests WHERE at < ?", (now - 86400,))
        minute, day = db.execute(
            "SELECT SUM(at > ?), COUNT(*) FROM requests WHERE uid = ? AND route = ?",
            (now - 60, uid_key, path)).fetchone()
        if (minute or 0) >= 5 or day >= 50:
            return False
        db.execute("INSERT INTO requests VALUES(?,?,?)", (uid_key, path, now))
    return True


def install_security(app):
    @app.before_request
    def authenticate():
        if request.method != "POST" or request.path not in COST_PATHS:
            return None
        header = request.headers.get("Authorization", "")
        if not header.startswith("Bearer ") or len(header) > 8192:
            return jsonify({"error": "Sign in to use this feature.", "error_code": "AUTH_REQUIRED"}), 401
        try:
            claims = verify_firebase_token(header[7:])
        except AuthUnavailable:
            return jsonify({"error": "Authentication service is unavailable.", "error_code": "AUTH_UNAVAILABLE"}), 503
        except Exception:
            return jsonify({"error": "Session is invalid or expired.", "error_code": "INVALID_TOKEN"}), 401
        uid = claims.get("uid") or claims.get("sub")
        if not isinstance(uid, str) or not uid or len(uid) > 128:
            return jsonify({"error_code": "INVALID_TOKEN"}), 401
        if not claims.get("email_verified") and not claims.get("phone_number"):
            return jsonify({"error": "Verify your account first.", "error_code": "VERIFICATION_REQUIRED"}), 403
        g.user_id = uid
        try:
            allowed = reserve_request(uid, request.path)
        except Exception:
            return jsonify({"error_code": "RATE_LIMIT_UNAVAILABLE"}), 503
        if not allowed:
            response = jsonify({"error": "Request limit reached. Try again later.", "error_code": "RATE_LIMITED"})
            response.headers["Retry-After"] = "60"
            return response, 429
        return None
