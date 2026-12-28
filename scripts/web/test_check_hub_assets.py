import struct
import sys
import tempfile
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import check_hub_assets as c  # noqa: E402


def enc_size(n):
    return bytes([n]) if n < 254 else b"\xfe" + struct.pack("<H", n)


def enc_str(s):
    b = s.encode()
    return b"\x07" + enc_size(len(b)) + b


def enc_manifest(keys):
    out = b"\x0d" + enc_size(len(keys))
    for k in keys:
        out += enc_str(k) + b"\x0c" + enc_size(1) + b"\x0d" + enc_size(1) + enc_str("asset") + enc_str(k)
    return out


def make_web(root, keys, present):
    a = Path(root) / "assets"
    a.mkdir(parents=True)
    (a / "AssetManifest.bin").write_bytes(enc_manifest(keys))
    for k in present:
        p = a / k
        p.parent.mkdir(parents=True, exist_ok=True)
        p.write_bytes(b"x")


KEY = "packages/lelexue_english/assets/audio/cat.wav"


class T(unittest.TestCase):
    def test_decode(self):
        m = c.decode_manifest(enc_manifest([KEY]))
        self.assertEqual(m[KEY][0]["asset"], KEY)

    def run_main(self, root, allow=None):
        argv = ["x", str(root)]
        if allow:
            argv += ["--allowlist", str(allow)]
        return c.main(argv)

    def test_all_present_passes(self):
        with tempfile.TemporaryDirectory() as r:
            make_web(r, [KEY], [KEY])
            self.assertEqual(self.run_main(r), 0)

    def test_missing_resource_fails(self):
        with tempfile.TemporaryDirectory() as r:
            make_web(r, [KEY], [])
            self.assertEqual(self.run_main(r), 1)

    def test_allowlist_with_reason_passes(self):
        with tempfile.TemporaryDirectory() as r, tempfile.TemporaryDirectory() as d:
            make_web(r, [KEY], [])
            al = Path(d) / "a.txt"
            al.write_text(f"{KEY}  # 测试放行\n", encoding="utf-8")
            self.assertEqual(self.run_main(r, al), 0)

    def test_allowlist_without_reason_rejected(self):
        with tempfile.TemporaryDirectory() as r, tempfile.TemporaryDirectory() as d:
            make_web(r, [KEY], [])
            al = Path(d) / "a.txt"
            al.write_text(f"{KEY}\n", encoding="utf-8")
            with self.assertRaises(SystemExit):
                self.run_main(r, al)


if __name__ == "__main__":
    unittest.main()
