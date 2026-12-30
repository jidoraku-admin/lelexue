import json
import tempfile
import unittest
from pathlib import Path

import check_edition_contract as c


def write(p: Path, text: str):
    p.parent.mkdir(parents=True, exist_ok=True)
    p.write_text(text, encoding="utf-8")


def good_tree(root: Path, subject="english"):
    a = root / "apps" / subject / "assets"
    write(a / "editions.json", json.dumps({
        "schema": 1, "subject": subject, "defaultEdition": "pep", "defaultVolume": "g3a",
        "editions": [{"code": "pep", "name": "x", "grades": [{"grade": 3, "volumes": [
            {"code": "g3a", "name": "上册", "catalog": "pep/g3a/catalog.json", "status": "published"}]}]}]}))
    write(a / "pep/g3a/catalog.json", json.dumps({
        "schema": 1, "edition": "pep", "volume": "g3a",
        "units": [{"code": "u01", "title": "t", "lessons": [
            {"code": "l01", "title": "l", "files": {"learn": "learn/u01.json"}}]}],
        "files": {"words": "words.json"}}))
    write(a / "pep/g3a/words.json", "[]")
    write(a / "pep/g3a/learn/u01.json", "{}")


class EditionContractTest(unittest.TestCase):
    def run_check(self, root):
        return c.run(Path(root))

    def test_good_tree_passes(self):
        with tempfile.TemporaryDirectory() as d:
            root = Path(d)
            good_tree(root)
            errors, hits, unmigrated = self.run_check(root)
            self.assertEqual(errors, [])
            self.assertEqual(hits, [])
            self.assertNotIn("english", unmigrated)
            self.assertIn("math", unmigrated)

    def test_missing_file_and_path_mismatch(self):
        with tempfile.TemporaryDirectory() as d:
            root = Path(d)
            good_tree(root)
            (root / "apps/english/assets/pep/g3a/words.json").unlink()
            cat = root / "apps/english/assets/pep/g3a/catalog.json"
            data = json.loads(cat.read_text(encoding="utf-8"))
            data["volume"] = "g3b"
            cat.write_text(json.dumps(data), encoding="utf-8")
            errors, _, _ = self.run_check(root)
            self.assertTrue(any("不一致" in e for e in errors))
            self.assertTrue(any("words" in e for e in errors))

    def test_default_must_be_published(self):
        with tempfile.TemporaryDirectory() as d:
            root = Path(d)
            good_tree(root)
            p = root / "apps/english/assets/editions.json"
            data = json.loads(p.read_text(encoding="utf-8"))
            data["editions"][0]["grades"][0]["volumes"][0]["status"] = "draft"
            p.write_text(json.dumps(data), encoding="utf-8")
            errors, _, _ = self.run_check(root)
            self.assertTrue(any("published" in e for e in errors))

    def test_bad_codes_and_duplicates(self):
        with tempfile.TemporaryDirectory() as d:
            root = Path(d)
            good_tree(root)
            cat = root / "apps/english/assets/pep/g3a/catalog.json"
            data = json.loads(cat.read_text(encoding="utf-8"))
            data["units"].append({"code": "u01", "lessons": []})
            data["units"].append({"code": "unit2", "lessons": []})
            cat.write_text(json.dumps(data), encoding="utf-8")
            errors, _, _ = self.run_check(root)
            self.assertEqual(len([e for e in errors if "单元码" in e]), 2)

    def test_hardcode_scan(self):
        with tempfile.TemporaryDirectory() as d:
            root = Path(d)
            write(root / "apps/math/lib/a.dart", "\n".join([
                "// 'pep' 注释不算",
                "final p = 'assets/data/unit1.json';",
                "const e = 'pep';",
                "const v = 'g3a';",
                "const t = 'Unit 1';",
                "const n = '人教版三年级上册';",
                "final ok = 'assets/common/click.mp3';",
            ]))
            hits = c.check_code(root, "math")
            self.assertEqual([h[2] for h in hits], ["H1", "H2", "H3", "H4", "H5"])

    def test_two_letter_edition_code_ok_and_legacy_marker(self):
        # 契约 1.1 的例子 rj 是两位；兼容旧进度的固定常量行内写标记可放行，不带标记仍报 H2。
        with tempfile.TemporaryDirectory() as d:
            root = Path(d)
            good_tree(root)
            ed = root / "apps/english/assets/editions.json"
            ed.write_text(ed.read_text(encoding="utf-8").replace('"pep"', '"rj"'), encoding="utf-8")
            errors, _, _ = self.run_check(root)
            self.assertFalse(any("版本码" in e for e in errors), errors)
            lib = root / "apps/english/lib/a.dart"
            write(lib, "const e = 'pep';\n")
            _, hits, _ = self.run_check(root)
            self.assertTrue(any(h[2] == "H2" for h in hits))
            write(lib, "const e = 'pep'; // edition-contract: legacy 旧键\n")
            _, hits, _ = self.run_check(root)
            self.assertEqual(hits, [])

    def test_strict_exit_code(self):
        with tempfile.TemporaryDirectory() as d:
            self.assertEqual(c.main(["x", d]), 0)
            self.assertEqual(c.main(["x", d, "--strict"]), 1)


if __name__ == "__main__":
    unittest.main()
