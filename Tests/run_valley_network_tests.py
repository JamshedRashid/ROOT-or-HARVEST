"""Run the existing ENet client checks on Windows or macOS with a chosen Godot binary."""
from pathlib import Path
import argparse
import os
import shutil
import subprocess
import tempfile
import time
import uuid

parser = argparse.ArgumentParser()
parser.add_argument('--godot', default=os.environ.get('GODOT', shutil.which('godot') or shutil.which('godot4')))
parser.add_argument('--project', type=Path, default=Path(__file__).resolve().parents[1])
parser.add_argument('--output', type=Path, default=Path(tempfile.mkdtemp(prefix='friends-valley-network-')))
parser.add_argument('--counts', type=int, nargs='+', default=[2, 3, 4, 5, 6])
parser.add_argument('--port', type=int, default=24790)
args = parser.parse_args()
if not args.godot:
    parser.error('Pass --godot with the path to the Godot executable, or set GODOT.')
args.output.mkdir(parents=True, exist_ok=True)
base = [args.godot, '--headless', '--path', str(args.project)]
flags = subprocess.CREATE_NO_WINDOW if os.name == 'nt' else 0
server_log = (args.output / 'server.log').open('w', encoding='utf-8')
server = subprocess.Popen(base + ['--script', 'res://Tools/Server/valley_server_runner.gd', '--', f'--port={args.port}', '--automated-test'], stdout=server_log, stderr=subprocess.STDOUT, creationflags=flags)
results = []
processes = []
try:
    time.sleep(1)
    if server.poll() is not None:
        raise RuntimeError('Dedicated server exited before connection checks.')
    for count in args.counts:
        room = 'test-' + uuid.uuid4().hex[:14]
        clients = []
        handles = []
        logs = []
        for index in range(count):
            path = args.output / f'{count}-client-{index}.log'
            log = path.open('w', encoding='utf-8')
            handles.append(log)
            logs.append(path)
            command = base + ['--script', 'res://Tests/valley_network_client.gd', '--', f'--port={args.port}', f'--room={room}', f'--name=Player{index}', f'--capacity={count}', f'--count={count}', '--duration=18']
            if index == 1:
                command += ['--ui']
            if index == 0:
                command += ['--create', '--move', '--duration=20']
            process = subprocess.Popen(command, stdout=log, stderr=subprocess.STDOUT, creationflags=flags)
            clients.append(process)
            processes.append(process)
            if index == 0:
                time.sleep(1)
        # A loaded UI client can start later than the minimal headless peers.
        # Do not let the overflow probe take its slot before it joins.
        deadline = time.monotonic() + 12
        while time.monotonic() < deadline:
            if all('STATUS: Joined Friends' in path.read_text(encoding='utf-8', errors='replace') for path in logs):
                break
            if any(process.poll() is not None for process in clients):
                break
            time.sleep(0.1)
        full_path = args.output / f'{count}-full.log'
        full_log = full_path.open('w', encoding='utf-8')
        handles.append(full_log)
        extra = subprocess.Popen(base + ['--script', 'res://Tests/valley_network_client.gd', '--', f'--port={args.port}', f'--room={room}', '--name=Extra', '--full', '--duration=3'], stdout=full_log, stderr=subprocess.STDOUT, creationflags=flags)
        processes.append(extra)
        codes = [process.wait(timeout=25) for process in clients] + [extra.wait(timeout=6)]
        for handle in handles:
            handle.close()
        good = all(code == 0 for code in codes) and all('NETWORK CLIENT RESULT: PASS' in path.read_text(encoding='utf-8', errors='replace') and 'SCRIPT ERROR' not in path.read_text(encoding='utf-8', errors='replace') for path in logs + [full_path])
        results.append(good)
        print(f'{count} CLIENTS + FULL ROOM REJECTION: ' + ('PASS' if good else 'FAIL'), flush=True)
finally:
    for process in processes + [server]:
        if process.poll() is None:
            process.terminate()
            try:
                process.wait(timeout=5)
            except subprocess.TimeoutExpired:
                process.kill()
                process.wait()
    server_log.close()
server_text = (args.output / 'server.log').read_text(encoding='utf-8', errors='replace')
clean = not any(error in server_text for error in ['SCRIPT ERROR', 'Unable to send packet', 'rpc node checksum', 'is not allowed on node'])
results.append(clean)
print('SERVER CLEAN DISCONNECT CHECK: ' + ('PASS' if clean else 'FAIL'))
print('MULTIPLAYER GROUP RESULT: ' + str(sum(not item for item in results)) + ' failures')
print('Logs: ' + str(args.output))
raise SystemExit(0 if all(results) else 1)
