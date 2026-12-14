import sys
import tempfile
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import check_asset_paths as c  # noqa: E402


def make(root, subject, body):
    d = Path(root) / "apps" / subject / "lib"
    d.mkdir(parents=True)
    (d / "a.dart").write_text(body, encoding="utf-8")


class T(unittest.TestCase):
    def test_bare_assets_literal_fails(self):
        with tempfile.TemporaryDirectory() as r:
            make(r, "math", "final s = rootBundle.loadString('assets/u1.json');")
            self.assertEqual(len(c.scan(Path(r))), 1)

    def test_packages_prefix_passes(self):
        with tempfile.TemporaryDirectory() as r:
            make(r, "math", "rootBundle.loadString('packages/lelexue_math/assets/u1.json');")
            self.assertEqual(c.scan(Path(r)), [])

    def test_image_asset_fails(self):
        with tempfile.TemporaryDirectory() as r:
            make(r, "chinese", 'Image.asset("assets/x.png")')
            self.assertEqual(len(c.scan(Path(r))), 1)

    def test_repo_passes(self):
        self.assertEqual(c.scan(Path(__file__).resolve().parents[2]), [])


if __name__ == "__main__":
    unittest.main()
