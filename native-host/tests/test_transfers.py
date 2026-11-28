import errno
import tempfile
import unittest
from pathlib import Path
from unittest.mock import patch
import sys

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
import download_butler_host as host
import download_butler_host_v03 as wrapper


class Transfers(unittest.TestCase):
    def setUp(self):
        self.root = tempfile.TemporaryDirectory()
        self.addCleanup(self.root.cleanup)
        self.root = Path(self.root.name)
        self.src = self.root / "DownloadButler-0-test.zip"
        self.dst = self.root / "destination.zip"
        self.src.write_bytes(b"archival data" * 1024)
        self.info = {"stagingFilename": self.src.name, "destinationPath": str(self.dst), "created": 0}
        self.state = {"tickets": {"test": self.info}}
        self.message = {"ticket": "test", "stagingPath": str(self.src), "expectedSize": self.src.stat().st_size}

    def commit(self):
        with patch.object(host, "save_state"):
            return host.handle_commit(self.message, self.state)

    def test_no_metadata_operations(self):
        with patch.object(host.shutil, "copystat", side_effect=OSError(errno.EOPNOTSUPP, "unsupported")) as forbidden:
            self.assertTrue(self.commit()["ok"])
            forbidden.assert_not_called()
        self.assertFalse(self.src.exists())
        self.assertEqual(self.dst.read_bytes(), b"archival data" * 1024)
        self.assertNotIn("test", self.state["tickets"])
        self.assertTrue(self.commit()["replayed"])

    def test_failed_publish_preserves_source_and_existing_destination(self):
        self.dst.write_bytes(b"old")
        self.info["allowOverwrite"] = True
        with patch.object(host.os, "replace", side_effect=OSError(errno.EOPNOTSUPP, "unsupported")):
            with self.assertRaises(OSError):
                self.commit()
        self.assertTrue(self.src.exists())
        self.assertEqual(self.dst.read_bytes(), b"old")
        self.assertIn("test", self.state["tickets"])
        self.assertFalse(list(self.root.glob("*.part")))

    def test_existing_different_destination_is_not_overwritten(self):
        self.dst.write_bytes(b"other")
        with self.assertRaisesRegex(RuntimeError, "already exists"):
            self.commit()
        self.assertTrue(self.src.exists())
        self.assertEqual(self.dst.read_bytes(), b"other")

    def test_adopt_identical_existing_destination(self):
        self.dst.write_bytes(self.src.read_bytes())
        self.assertTrue(self.commit()["ok"])
        self.assertFalse(self.src.exists())

    def test_size_mismatch_retains_source(self):
        self.message["expectedSize"] += 1
        with self.assertRaisesRegex(RuntimeError, "size"):
            self.commit()
        self.assertTrue(self.src.exists())
        self.assertFalse(self.dst.exists())

    def test_failed_verification_retains_source(self):
        with patch.object(host, "file_digest", return_value="wrong"):
            with self.assertRaisesRegex(RuntimeError, "verification"):
                self.commit()
        self.assertTrue(self.src.exists())
        self.assertFalse(self.dst.exists())

    def test_pending_tickets_reserve_across_batches(self):
        reserved = host.reserved_names_for(self.state, self.root)
        self.assertNotEqual(wrapper.unique_destination(self.root, self.dst.name, reserved), self.dst)

    def test_old_ticket_is_retained(self):
        with patch.object(host, "STATE_FILE", self.root / "state.json"):
            host.STATE_FILE.write_text('{"tickets":{"old":{"created":0}}}')
            self.assertIn("old", host.load_state()["tickets"])


if __name__ == "__main__":
    unittest.main()
