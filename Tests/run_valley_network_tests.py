from pathlib import Path
import subprocess
import time
import uuid

project = Path(__file__).resolve().parents[1]
outputs = Path("/Users/jamshedrashid/Documents/Codex/2026-10-09/implement-a-farmer-in-the-existing/outputs")
godot = "/Users/jamshedrashid/Downloads/Godot.app/Contents/MacOS/Godot"
base = [godot, "--headless", "--path", str(project)]
port = 24790
server_log = (outputs / "valley-server-group-test.log").open("w")
server = subprocess.Popen(base + ["--script", "res://Tools/Server/valley_server_runner.gd", "--", f"--port={port}"], stdout=server_log, stderr=subprocess.STDOUT)
results = []
try:
 time.sleep(1)
 if server.poll() is not None:
  raise RuntimeError("Dedicated server exited before connection tests.")
 for count in [2, 3, 4, 5, 6]:
  room = "test-" + uuid.uuid4().hex[:14]
  clients = []
  handles = []
  for index in range(count):
   log = (outputs / f"valley-{count}-client-{index}.log").open("w")
   handles.append(log)
   args = base + ["--script", "res://Tests/valley_network_client.gd", "--", f"--port={port}", f"--room={room}", f"--name=Player{index}", f"--capacity={count}", f"--count={count}", "--duration=9"]
   if index == 1:
    args += ["--ui"]
   if index == 0:
    args += ["--create", "--move", "--duration=11"]
   clients.append(subprocess.Popen(args, stdout=log, stderr=subprocess.STDOUT))
   if index == 0:
    time.sleep(1)
  time.sleep(1)
  rejection_log = (outputs / f"valley-{count}-full.log").open("w")
  handles.append(rejection_log)
  extra = subprocess.Popen(base + ["--script", "res://Tests/valley_network_client.gd", "--", f"--port={port}", f"--room={room}", "--name=Extra", "--full", "--duration=3"], stdout=rejection_log, stderr=subprocess.STDOUT)
  codes = [process.wait(timeout=18) for process in clients]
  codes.append(extra.wait(timeout=6))
  for handle in handles:
   handle.close()
  logs = [outputs / f"valley-{count}-client-{index}.log" for index in range(count)] + [outputs / f"valley-{count}-full.log"]
  good = all(code == 0 for code in codes) and all("NETWORK CLIENT RESULT: PASS" in log.read_text() and "SCRIPT ERROR" not in log.read_text() for log in logs)
  results.append(good)
  print(f"DEDICATED SERVER {count} CLIENTS + FULL ROOM REJECTION: " + ("PASS" if good else "FAIL"), flush=True)
finally:
 server.terminate()
 try:
  server.wait(timeout=5)
 except subprocess.TimeoutExpired:
  server.kill()
  server.wait()
 server_log.close()
server_text = (outputs / "valley-server-group-test.log").read_text()
if any(error in server_text for error in ["SCRIPT ERROR", "Unable to send packet", "rpc node checksum", "is not allowed on node"]):
 results.append(False)
 print("SERVER CLEAN DISCONNECT CHECK: FAIL", flush=True)
else:
 print("SERVER CLEAN DISCONNECT CHECK: PASS", flush=True)
print("MULTIPLAYER GROUP RESULT: " + str(sum(not item for item in results)) + " failures", flush=True)
raise SystemExit(0 if len(results) == 5 and all(results) else 1)
