"""Exercise the installed Windows native messaging command launcher."""
import json
import os
from pathlib import Path
import struct
import subprocess

app = Path(os.environ["LOCALAPPDATA"]) / "Download Butler"
launcher = app / "host" / "download_butler_host.cmd"
message = json.dumps({"action": "status"}).encode("utf-8")
request = struct.pack("@I", len(message)) + message
# Match Chromium's cmd.exe launch path. Exercise real binary stdin/stdout pipes.
cmd = f'"{os.environ["COMSPEC"]}" /d /c ""{launcher}""'
result = subprocess.run(cmd, input=request, capture_output=True, timeout=60, check=True)
assert len(result.stdout) >= 4, result.stderr
length = struct.unpack("@I", result.stdout[:4])[0]
assert length == len(result.stdout[4:]), (result.stdout[:120], result.stderr)
response = json.loads(result.stdout[4:])
assert response["ok"] and response["version"] == "0.9.0", response
assert response["platform"] == "win32", response
print("Installed Python launcher returned a valid native messaging response.")
