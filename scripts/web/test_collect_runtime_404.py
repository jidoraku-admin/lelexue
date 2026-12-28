import sys
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import collect_runtime_404 as c


class T(unittest.TestCase):
    def test_key(self):
        self.assertEqual(c.asset_key("http://x/assets/assets/audio/cat.wav?v=1"), "assets/audio/cat.wav")
        self.assertIsNone(c.asset_key("http://x/main.dart.js"))

    def test_failures(self):
        recs = [
            ("http://x/assets/assets/audio/cat.wav", 404, "英语 > 学"),
            ("http://x/assets/packages/a/b.png", 200, "英语"),
            ("http://x/main.dart.js", 404, "首屏"),
        ]
        self.assertEqual(c.failures(recs), [("assets/audio/cat.wav", recs[0][0], "英语 > 学", 404)])


if __name__ == "__main__":
    unittest.main()
