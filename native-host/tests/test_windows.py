import json
import os
from pathlib import Path
import struct
import subprocess
import sys
import tempfile
import unittest
from unittest.mock import patch

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
import download_butler_host as core
import download_butler_host_v03 as wrapper


class WindowsSupport(unittest.TestCase):
    def test_reserved_names(self):
        for name in ("CON", "con.txt", "LPT1.zip", "COM².txt", "NUL", "AUX.txt", "CONIN$"):
            self.assertTrue(core.windows_reserved_name(name))
        for name in ("COM10", "console.txt", "normal.pdf"):
            self.assertFalse(core.windows_reserved_name(name))
        with patch.object(core.sys, "platform", "win32"):
            self.assertEqual(core.safe_filename_component("CON.txt"), "_CON.txt")

    def test_dialog_dispatch(self):
        folder = Path.home()
        with patch.object(core.sys, "platform", "win32"), patch.object(core, "windows_dialog", return_value="chosen") as dialog:
            self.assertEqual(core.choose_destination("file.zip", folder), "chosen")
            dialog.assert_called_once_with(folder, "file.zip")
            dialog.reset_mock()
            self.assertEqual(core.choose_folder(folder), "chosen")
            dialog.assert_called_once_with(folder)

    def test_status_protocol(self):
        payload = json.dumps({"action": "status"}).encode()
        payload += b" " * ((10 - len(payload)) % 256)
        with tempfile.TemporaryDirectory() as tmp:
            env = dict(os.environ, LOCALAPPDATA=tmp, XDG_CONFIG_HOME=tmp, HOME=tmp)
            result = subprocess.run([sys.executable, str(Path(wrapper.__file__))],
                input=struct.pack("@I", len(payload)) + payload, capture_output=True,
                env=env, timeout=20, check=True)
        length, = struct.unpack("@I", result.stdout[:4])
        self.assertEqual(length, len(result.stdout[4:]))
        self.assertEqual(json.loads(result.stdout[4:])["version"], wrapper.VERSION)

    def test_lock_released_after_exception(self):
        with tempfile.TemporaryDirectory() as tmp, patch.object(core, "STATE_DIR", Path(tmp)):
            with self.assertRaises(ValueError):
                with wrapper.host_state_lock():
                    raise ValueError("test")
            with wrapper.host_state_lock():
                pass

    def test_process_lock_serializes(self):
        child = (
            "from pathlib import Path; import sys; "
            "import download_butler_host as core; import download_butler_host_v03 as host; "
            "core.STATE_DIR=Path(sys.argv[1]); "
            "exec('with host.host_state_lock():\\n print(\"acquired\", flush=True)')"
        )
        with tempfile.TemporaryDirectory() as tmp, patch.object(core, "STATE_DIR", Path(tmp)):
            proc = None
            try:
                with wrapper.host_state_lock():
                    proc = subprocess.Popen([sys.executable, "-c", child, tmp],
                        cwd=Path(wrapper.__file__).parent, stdout=subprocess.PIPE, stderr=subprocess.PIPE)
                    with self.assertRaises(subprocess.TimeoutExpired):
                        proc.communicate(timeout=0.75)
                out, err = proc.communicate(timeout=10)
                self.assertEqual(proc.returncode, 0, err)
                self.assertIn(b"acquired", out)
            finally:
                if proc is not None and proc.poll() is None:
                    proc.kill()
                    proc.communicate()
