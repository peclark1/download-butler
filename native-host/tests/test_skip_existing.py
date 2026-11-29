import tempfile
import unittest
from pathlib import Path
from unittest.mock import patch
import sys

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
import download_butler_host as core
import download_butler_host_v03 as host


class SkipExisting(unittest.TestCase):
    def setUp(self):
        tmp = tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        self.root = Path(tmp.name).resolve()
        self.state = {"tickets": {}}

    def item(self, name="archive.zip", dirs=None):
        return {"url": "https://example.test/" + name, "filename": name, "relativeDirs": dirs or []}

    def prepare(self, items, **options):
        with patch.object(core, "choose_folder", return_value=str(self.root)), patch.object(core, "save_state"):
            return host.handle_prepare_batch({"items": items, "saveMetadata": False, **options}, self.state)

    def test_all_existing_no_tickets(self):
        (self.root / "archive.zip").write_bytes(b"existing")
        result = self.prepare([self.item()])
        self.assertTrue(result["ok"])
        self.assertEqual(result["items"], [])
        self.assertEqual(len(result["skipped"]), 1)
        self.assertEqual(self.state["tickets"], {})
        self.assertEqual((self.root / "archive.zip").read_bytes(), b"existing")

    def test_only_missing_queued(self):
        (self.root / "archive.zip").write_bytes(b"x")
        result = self.prepare([self.item(), self.item("new.zip")])
        self.assertEqual(len(result["skipped"]), 1)
        self.assertEqual([x["targetFilename"] for x in result["items"]], ["new.zip"])
        self.assertEqual(len(self.state["tickets"]), 1)

    def test_zero_byte_blocked_not_skipped(self):
        (self.root / "archive.zip").touch()
        result = self.prepare([self.item()])
        self.assertEqual(len(result["blocked"]), 1)
        self.assertFalse(result["skipped"])
        self.assertFalse(result["items"])

    def test_pending_missing_blocked(self):
        self.state["tickets"]["old"] = {"destinationPath": str(self.root / "archive.zip")}
        result = self.prepare([self.item()])
        self.assertEqual(len(result["blocked"]), 1)
        self.assertFalse(result["items"])
        self.assertIn("old", self.state["tickets"])

    def test_rename_opt_out(self):
        (self.root / "archive.zip").write_bytes(b"x")
        result = self.prepare([self.item()], skipExisting=False)
        self.assertEqual(result["items"][0]["targetFilename"], "archive (1).zip")
        self.assertFalse(result["skipped"])

    def test_recursive_exact_destination(self):
        (self.root / "one").mkdir()
        (self.root / "one" / "archive.zip").write_bytes(b"x")
        result = self.prepare([self.item(dirs=["one"]), self.item(dirs=["two"])])
        self.assertEqual(len(result["skipped"]), 1)
        self.assertEqual(len(result["items"]), 1)
        self.assertEqual(Path(result["items"][0]["destinationPath"]).parent, self.root / "two")

    def test_numbered_source_names_are_literal(self):
        (self.root / "archive.zip").write_bytes(b"x")
        result = self.prepare([self.item("archive.zip.1")])
        self.assertEqual(result["items"][0]["targetFilename"], "archive.zip.1")


if __name__ == "__main__":
    unittest.main()
