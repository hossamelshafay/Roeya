"""Isolated verifier/limiter fixtures. Production middleware still executes."""
from contextlib import contextmanager
from backend.core import security


@contextmanager
def verified_account():
    old_verify, old_limit = security.verify_firebase_token, security.reserve_request
    security.verify_firebase_token = lambda token: {"uid": "offline-test-user", "email_verified": True}
    security.reserve_request = lambda uid, path: True
    try:
        yield
    finally:
        security.verify_firebase_token, security.reserve_request = old_verify, old_limit


class OfflineClient:
    def __init__(self, client):
        self.client = client

    def get(self, *args, **kwargs):
        return self.client.get(*args, **kwargs)

    def post(self, *args, **kwargs):
        headers = dict(kwargs.pop("headers", {}))
        headers["Authorization"] = "Bearer isolated-offline-test"
        with verified_account():
            return self.client.post(*args, headers=headers, **kwargs)
