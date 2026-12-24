import json
import os
import tempfile
import unittest

import export_adopted as ex

SAMPLE = [
    {"id": 12, "owner": "math", "subject": "math", "unit": 3, "lesson": 2, "target_id": "story1",
     "position_sec": 41, "scene_id": "s7", "category": "content_error", "submitter_role": "teacher",
     "text": "得数错", "adopt_note": "改为 12", "status": "adopted", "account_id": "acc-SECRET"},
    {"id": 5, "owner": "math", "subject": "math", "category": "bug", "submitter_role": "student",
     "text": "卡住", "adopt_note": "修", "status": "done", "account_id": "acc-SECRET2"},
    {"id": 9, "owner": "english", "subject": "english", "category": "picture_sound",
     "submitter_role": "student", "text": "", "adopt_note": "换图", "status": "adopted"},
]


class ExportTest(unittest.TestCase):
    def run_export(self, items):
        d = tempfile.mkdtemp()
        ex.write_all(items, d)
        return d

    def read(self, d, name):
        with open(os.path.join(d, name), encoding="utf-8") as f:
            return f.read()

    def test_split_by_owner(self):
        d = self.run_export(SAMPLE)
        self.assertEqual(sorted(os.listdir(d)), ["数学.md", "英语.md"])

    def test_no_account(self):
        d = self.run_export(SAMPLE)
        for n in os.listdir(d):
            self.assertNotIn("acc-", self.read(d, n))
            self.assertNotIn("account", self.read(d, n))

    def test_done_at_end(self):
        t = self.read(self.run_export(SAMPLE), "数学.md")
        self.assertLess(t.index("#12"), t.index("## 已处理"))
        self.assertGreater(t.index("#5"), t.index("## 已处理"))
        self.assertIn("改为 12", t)
        self.assertIn("老师", t)

    def test_stable_regardless_of_order(self):
        a = self.read(self.run_export(SAMPLE), "数学.md")
        b = self.read(self.run_export(list(reversed(SAMPLE))), "数学.md")
        self.assertEqual(a, b)

    def test_cli_input(self):
        d = tempfile.mkdtemp()
        src = os.path.join(d, "s.json")
        with open(src, "w", encoding="utf-8") as f:
            json.dump({"items": SAMPLE}, f)
        out = os.path.join(d, "out")
        self.assertEqual(ex.main(["--input", src, "--out", out]), 0)
        self.assertTrue(os.path.exists(os.path.join(out, "英语.md")))


class CamelCaseTest(unittest.TestCase):
    def test_service_shape(self):
        # identity 服务 AdminItem 的实际形状（小驼峰）；联调发现脚本曾只认下划线
        item = {"id": 3, "owner": "math", "subject": "math", "unit": "3", "lesson": "2", "targetId": "story1",
                "positionSec": 41, "sceneId": "s7", "category": "content_error", "submitterRole": "teacher",
                "text": "得数错", "adoptNote": "改为 12", "status": "adopted"}
        out = ex.render_item(ex.unwrap({"items": [item]})[0])
        for s in ("story1", "41 秒", "s7", "老师", "得数错", "改为 12"):
            self.assertIn(s, out)


if __name__ == "__main__":
    unittest.main()
