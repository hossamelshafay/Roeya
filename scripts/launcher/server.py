"""Own one Flask process and its model caches; no changes to backend contracts."""
import argparse
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
import json
import logging
import os
from pathlib import Path
import secrets
import threading
import time

from launcher_common import RUNTIME, atomic_json, file_lock, process_birth
from readiness import configure_backend, warmup


def run(args):
    run_dir = Path(args.run_dir).resolve()
    stop = threading.Event()
    guard = threading.Lock()
    token = secrets.token_urlsafe(32)
    status = {'pid': os.getpid(), 'birth': process_birth(os.getpid()),
              'run_id': run_dir.name, 'port': args.port, 'host': args.host,
              'phase': 'STARTING', 'all_ready': False, 'started_at': time.time(),
              'services': {}, 'control_token': token, 'control_port': None}
    server_holder = []

    def save():
        atomic_json(run_dir / 'state.json', status)

    def publish(name, state, detail, **extra):
        with guard:
            status['services'][name] = {'status': state, 'detail': detail, **extra}
            save()
        logging.info('%s: %s - %s', name, state, detail)

    class Control(BaseHTTPRequestHandler):
        def log_message(self, *unused):
            pass

        def respond(self, code, value):
            body = json.dumps(value).encode()
            self.send_response(code)
            self.send_header('Content-Type', 'application/json')
            self.send_header('Content-Length', str(len(body)))
            self.end_headers()
            self.wfile.write(body)

        def authorized(self):
            return secrets.compare_digest(self.headers.get('Authorization', ''), 'Bearer ' + token)

        def do_GET(self):
            if not self.authorized():
                return self.respond(403, {'error': 'Forbidden'})
            if self.path != '/status':
                return self.respond(404, {})
            with guard:
                value = {key: item for key, item in status.items() if key != 'control_token'}
                self.respond(200, value)

        def do_POST(self):
            if not self.authorized():
                return self.respond(403, {'error': 'Forbidden'})
            if self.path != '/stop':
                return self.respond(404, {})
            self.respond(200, {'stopping': True})
            stop.set()

    control = ThreadingHTTPServer(('127.0.0.1', 0), Control)
    control.daemon_threads = True
    status['control_port'] = control.server_port
    save()
    threading.Thread(target=control.serve_forever, daemon=True).start()

    def initialize():
        try:
            configure_backend()
            from backend.app import app
            failures = warmup(app, publish, stop, remote=args.verify_remote and not args.no_remote)
            if stop.is_set():
                return
            from werkzeug.serving import make_server
            # No debug reloader/multiprocessing: one model cache per backend.
            api = make_server(args.host, args.port, app, threaded=True)
            server_holder.append(api)
            threading.Thread(target=api.serve_forever, daemon=True).start()
            publish('HTTP API', 'READY', f'Listening on {args.host}:{args.port}; reloader disabled')
            with guard:
                status['phase'] = 'DEGRADED' if failures else 'READY'
                status['all_ready'] = not failures
                save()
        except BaseException as exc:
            publish('HTTP API', 'FAILED', f'Startup failed: {type(exc).__name__}; see server log')
            with guard:
                status['phase'] = 'FAILED'
                save()
            stop.set()

    threading.Thread(target=initialize, daemon=True).start()
    try:
        stop.wait()
    finally:
        with guard:
            status['phase'] = 'STOPPING'
            status['all_ready'] = False
            save()
        for api in server_holder:
            api.shutdown()
            api.server_close()
        control.shutdown()
        control.server_close()
        with guard:
            status['phase'] = 'STOPPED'
            save()
        logging.info('Managed ROEYA process stopped; no other process was signaled.')


if __name__ == '__main__':
    parser = argparse.ArgumentParser()
    parser.add_argument('--run-dir', required=True)
    parser.add_argument('--port', type=int, required=True)
    parser.add_argument('--host', required=True)
    parser.add_argument('--no-remote', action='store_true')
    parser.add_argument('--verify-remote', action='store_true')
    arguments = parser.parse_args()
    try:
        with file_lock(RUNTIME / 'server.lock', timeout=0):
            run(arguments)
    except TimeoutError:
        print('Another managed ROEYA server already holds the model lock.', flush=True)
        raise SystemExit(1)
