import json
import tempfile
import unittest
from pathlib import Path

import upload_media as u

ENV = dict(OSS_ACCESS_KEY_ID="id", OSS_ACCESS_KEY_SECRET="sec", OSS_BUCKET="b", OSS_ENDPOINT="oss.example.com")


class FakeResp:
    status = 200

    def __enter__(self):
        return self

    def __exit__(self, *a):
        return False


class T(unittest.TestCase):
    def setUp(self):
        self.t = tempfile.TemporaryDirectory()
        self.root = Path(self.t.name)
        (self.root / "audio").mkdir()
        (self.root / "audio" / "a1.mp3").write_bytes(b"hello")
        (self.root / "audio" / "cover.png").write_bytes(b"x")
        (self.root / "student_recordings").mkdir()
        (self.root / "student_recordings" / "r.mp3").write_bytes(b"x")

    def tearDown(self):
        self.t.cleanup()

    def test_key_has_hash_and_version(self):
        items, rejected = u.plan([self.root / "audio"], "media", "v2")
        self.assertEqual(len(items), 1)
        self.assertRegex(items[0][2], r"^media/v2/audio/a1\.[0-9a-f]{8}\.mp3$")
        self.assertEqual(len(rejected), 1)  # png 不是媒体

    def test_hash_changes_with_content(self):
        k1 = u.plan([self.root / "audio"], "m", "v1")[0][0][2]
        (self.root / "audio" / "a1.mp3").write_bytes(b"other")
        self.assertNotEqual(k1, u.plan([self.root / "audio"], "m", "v1")[0][0][2])

    def test_rejects_recordings_dir_and_file(self):
        items, rejected = u.plan([self.root / "student_recordings"], "m", "v1")
        self.assertEqual(items, [])
        self.assertEqual(len(rejected), 1)
        items, rejected = u.plan([self.root / "student_recordings" / "r.mp3"], "m", "v1")
        self.assertEqual(items, [])
        self.assertEqual(len(rejected), 1)

    def test_dry_run_no_network(self):
        def boom(*a, **k):
            raise AssertionError("干跑不应联网")
        rc = u.main([str(self.root / "audio" / "a1.mp3")], env={}, opener=boom)
        self.assertEqual(rc, 0)

    def test_upload_requires_env(self):
        self.assertEqual(u.main([str(self.root / "audio" / "a1.mp3"), "--upload"], env={}), 1)

    def test_upload_and_manifest(self):
        seen = []

        def op(req, timeout=0):
            seen.append(req)
            return FakeResp()
        m = self.root / "m.json"
        rc = u.main([str(self.root / "audio" / "a1.mp3"), "--upload", "--manifest", str(m)], env=ENV, opener=op)
        self.assertEqual(rc, 0)
        self.assertEqual(len(seen), 1)
        r = seen[0]
        self.assertEqual(r.get_header("Cache-control"), u.CACHE)
        self.assertTrue(r.get_header("Authorization").startswith("OSS id:"))
        self.assertNotIn("sec", r.get_header("Authorization"))
        self.assertEqual(len(json.loads(m.read_text())), 1)

    def test_upload_failure_exit_1(self):
        def op(req, timeout=0):
            raise OSError("x")
        self.assertEqual(u.main([str(self.root / "audio" / "a1.mp3"), "--upload"], env=ENV, opener=op), 1)

    def test_sign_stable(self):
        self.assertEqual(u.sign("s", "PUT", "audio/mpeg", "d", "/b/k"), u.sign("s", "PUT", "audio/mpeg", "d", "/b/k"))


if __name__ == "__main__":
    unittest.main()
