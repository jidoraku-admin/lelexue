import importlib.util
import tempfile
import unittest
from pathlib import Path

spec = importlib.util.spec_from_file_location(
    "cer", Path(__file__).with_name("check_external_requests.py"))
cer = importlib.util.module_from_spec(spec)
spec.loader.exec_module(cer)


def make(root: Path, extra_js="", index="<html></html>", local_ck=True, font=True):
    (root / "canvaskit").mkdir(parents=True)
    (root / "assets").mkdir()
    (root / "assets/FontManifest.json").write_text(
        '[{"family":"packages/shared/NotoSansSC"}]' if font else "[]")
    (root / "index.html").write_text(index)
    flag = '"useLocalCanvasKit":true' if local_ck else '"useLocalCanvasKit":false'
    (root / "flutter_bootstrap.js").write_text(
        f'{flag};"https://www.gstatic.com/flutter-canvaskit/x/"')
    (root / "main.dart.js").write_text(
        '"https://fonts.gstatic.com/s/" "https://docs.flutter.dev/x" ' + extra_js)


class T(unittest.TestCase):
    def run_scan(self, **kw):
        with tempfile.TemporaryDirectory() as d:
            make(Path(d), **kw)
            return cer.scan(Path(d))[1]

    def test_clean(self):
        self.assertEqual(self.run_scan(), [])

    def test_unknown_url_fails(self):
        self.assertTrue(self.run_scan(extra_js='"https://fonts.googleapis.com/css"'))

    def test_external_script_fails(self):
        self.assertTrue(self.run_scan(index='<script src="https://cdn.x.com/a.js"></script>'))

    def test_remote_canvaskit_fails(self):
        self.assertTrue(self.run_scan(local_ck=False))

    def test_missing_font_fails(self):
        self.assertTrue(self.run_scan(font=False))


if __name__ == "__main__":
    unittest.main()
