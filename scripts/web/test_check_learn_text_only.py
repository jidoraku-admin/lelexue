import sys
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import check_learn_text_only as c  # noqa: E402

CTX = {"math_ids": {"views3"}, "art_ok": True, "ill_ok": True}


class T(unittest.TestCase):
    def test_math_text_only_screen_detected(self):
        self.assertEqual(c.classify("math", {"type": "scene", "text": "x"}, CTX), "text")

    def test_math_known_visual_ok_unknown_broken(self):
        self.assertEqual(c.classify("math", {"visual": "views3"}, CTX), "ok")
        self.assertEqual(c.classify("math", {"visual": "nope"}, CTX), "broken")

    def test_physics_text_template_is_text_demo(self):
        s = {"type": "phenomenon", "visual": {"template": "compare"}}
        self.assertEqual(c.classify("physics", s, CTX), "textdemo")
        self.assertEqual(c.classify("physics", {"visual": {"template": "drag_param"}}, CTX), "ok")
        self.assertEqual(c.classify("physics", {"type": "sim", "simId": "a"}, CTX), "ok")

    def test_chinese_art_missing_file_is_broken(self):
        s = {"visual": {"kind": "art"}}
        ctx = dict(CTX)
        ctx["art_ok"] = False
        self.assertEqual(c.classify("chinese", s, ctx), "broken")

    def test_english_has_no_visual(self):
        self.assertEqual(c.classify("english", {"type": "scene"}, CTX), "text")

    def test_scan_real_repo(self):
        res = c.scan(Path(__file__).resolve().parents[2])
        self.assertGreater(len(res["english"]["text_only"]), 0)
        self.assertEqual(res["chemistry"]["text_only"], [])


if __name__ == "__main__":
    unittest.main()
