"""Windows one-click lifecycle controller. Never kills by port or process name."""
import argparse
import datetime
import json
import os
from pathlib import Path
import socket
import subprocess
import sys
import time
from urllib.request import ProxyHandler, Request, build_opener

from launcher_common import (BACKEND, HERE, RUNTIME, atomic_json, file_lock,
                             process_birth, read_json, same_process)


def state():
    active = read_json(RUNTIME / 'active.json')
    if not active:
        return None
    run_dir = (RUNTIME / active['run_id']).resolve()
    if run_dir.parent != RUNTIME.resolve():
        raise RuntimeError('Invalid launcher run directory')
    return read_json(run_dir / 'state.json') or active


def control(value, operation='status'):
    if not same_process(value) or not value.get('control_port') or not value.get('control_token'):
        raise RuntimeError('Managed process identity/control channel is unavailable')
    request = Request(f'http://127.0.0.1:{value["control_port"]}/{operation}',
                      data=b'' if operation == 'stop' else None,
                      headers={'Authorization': 'Bearer ' + value['control_token']})
    with build_opener(ProxyHandler({})).open(request, timeout=3) as response:
        result = json.load(response)
    if operation == 'status' and (result.get('pid') != value['pid'] or
                                 result.get('run_id') != value['run_id']):
        raise RuntimeError('Control identity mismatch; refusing action')
    return result


def port_open(port):
    try:
        with socket.create_connection(('127.0.0.1', port), timeout=0.5):
            return True
    except OSError:
        return False


def show(value):
    if not value or not same_process(value):
        print('ROEYA managed backend: STOPPED')
        print(f'Port 5000: {"IN USE (unmanaged; untouched)" if port_open(5000) else "free"}')
        return 3
    try:
        live = control(value)
    except Exception as exc:
        print(f'Managed PID {value["pid"]} exists but control is unavailable ({type(exc).__name__}).')
        print('No process will be replaced or killed.')
        return 1
    print(f'ROEYA: {live["phase"]} | PID {live["pid"]} | API {live["host"]}:{live["port"]}')
    print(f'API port: {"LISTENING" if port_open(live["port"]) else "not listening"}')
    print(f'Private launcher control: 127.0.0.1:{value["control_port"]} (authenticated)')
    for name, item in live['services'].items():
        print(f'  {name}: {item["status"]} - {item["detail"]}')
    print('Legacy joblib artifacts: inactive; not used by current API; not duplicated.')
    print(f'Logs: {RUNTIME / value["run_id"]}')
    if live['all_ready']:
        print('ALL REQUIRED MODELS VERIFIED READY for inference at startup.')
        return 0
    print('NOT ALL MODELS READY. Available API stays running; review BLOCKED/UNVERIFIED entries.')
    return 2


def spawn(args):
    old = state()
    if same_process(old):
        print('Reusing the existing launcher process. No model or remote check is repeated.')
        return show(old), None
    # Fail before warming any model/provider if another app owns the API port.
    with socket.socket() as probe:
        probe.setsockopt(socket.SOL_SOCKET, socket.SO_EXCLUSIVEADDRUSE, 1)
        try:
            probe.bind((args.host, args.port))
        except OSError:
            print(f'PORT CONFLICT: {args.host}:{args.port} is in use. Existing process left untouched.')
            return 1, None
    run_id = datetime.datetime.now().strftime('%Y%m%d-%H%M%S-') + os.urandom(4).hex()
    run_dir = RUNTIME / run_id
    run_dir.mkdir(parents=True)
    command = [sys.executable, '-u', str(HERE / 'server.py'), '--run-dir', str(run_dir),
               '--port', str(args.port), '--host', args.host]
    if args.no_remote or not args.verify_remote:
        command.append('--no-remote')
    else:
        command.append('--verify-remote')
    environment = os.environ.copy()
    environment['PYTHONUNBUFFERED'] = '1'
    environment['PYTHONIOENCODING'] = 'utf-8'
    with (run_dir / 'stdout.log').open('ab') as out, (run_dir / 'stderr.log').open('ab') as err:
        child = subprocess.Popen(command, cwd=BACKEND, env=environment, stdout=out, stderr=err,
                                 creationflags=subprocess.CREATE_NO_WINDOW)
    value = {'pid': child.pid, 'birth': process_birth(child.pid), 'run_id': run_id,
             'port': args.port, 'host': args.host}
    atomic_json(RUNTIME / 'active.json', value)
    return None, value


def start(args):
    with file_lock(RUNTIME / 'command.lock', timeout=2):
        result, value = spawn(args)
    if value is None:
        return result
    run_dir = RUNTIME / value['run_id']
    child_pid = value['pid']
    print(f'Started managed PID {child_pid}. Waiting for actual model inference checks...', flush=True)
    print(f'Startup log: {run_dir / "stderr.log"}', flush=True)
    deadline = time.monotonic() + args.timeout
    last = ''
    while time.monotonic() < deadline:
        current = state()
        if not same_process(value):
            print(f'Startup process exited. Review {run_dir / "stderr.log"}')
            return 1
        if current.get('control_port'):
            try:
                live = control(current)
                progress = ', '.join(f'{name}={item["status"]}' for name, item in live['services'].items())
                if progress != last:
                    print(progress, flush=True)
                    last = progress
                if live['phase'] != 'STARTING':
                    return show(current)
            except Exception:
                pass
        time.sleep(0.5)
    print('STARTUP TIMEOUT: not declared ready. Use status_roeya.bat or stop_roeya.bat.')
    return 1


def stop():
    value = state()
    if not same_process(value):
        print('No owned ROEYA process is running. No processes were stopped.')
        return 0
    try:
        # Verify run identity before sending the unique per-run authorization.
        control(value)
        control(value, 'stop')
    except Exception as exc:
        print(f'Refusing to signal an unverified process ({type(exc).__name__}).')
        print('Process left untouched. Review startup logs.')
        return 1
    deadline = time.monotonic() + 30
    while same_process(value) and time.monotonic() < deadline:
        time.sleep(0.2)
    if same_process(value):
        print('Graceful shutdown is still pending; no force-kill was issued. Check status/logs.')
        return 1
    print(f'Stopped only launcher-owned PID {value["pid"]}; model memory released.')
    return 0


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument('action', choices=['start', 'stop', 'status'])
    parser.add_argument('--port', type=int, default=5000)
    parser.add_argument('--host', default='0.0.0.0', choices=['0.0.0.0', '127.0.0.1'])
    parser.add_argument('--timeout', type=int, default=420)
    parser.add_argument('--no-remote', action='store_true', help='Diagnostic only: remote models stay UNVERIFIED')
    parser.add_argument('--verify-remote', action='store_true', help='Explicitly allow paid provider verification')
    args = parser.parse_args()
    if os.name != 'nt' or not 1 <= args.port <= 65535:
        raise RuntimeError('Windows and a valid TCP port are required')
    if args.action == 'start':
        return start(args)
    if args.action == 'stop':
        with file_lock(RUNTIME / 'command.lock', timeout=2):
            return stop()
    return show(state())


if __name__ == '__main__':
    RUNTIME.mkdir(parents=True, exist_ok=True)
    # Persist command output too, including conflicts and preflight failures.
    class Tee:
        def __init__(self, original):
            self.original = original

        def write(self, message):
            self.original.write(message)
            with (RUNTIME / 'launcher.log').open('a', encoding='utf-8') as log:
                log.write(message)

        def flush(self):
            self.original.flush()

    sys.stdout = Tee(sys.stdout)
    sys.stderr = Tee(sys.stderr)
    try:
        raise SystemExit(main())
    except (Exception, KeyboardInterrupt) as error:
        print(f'Launcher command failed: {type(error).__name__}. No unrelated processes were signaled.')
        raise SystemExit(1)
