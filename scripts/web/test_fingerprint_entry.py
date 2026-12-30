import tempfile
import unittest
from pathlib import Path

import fingerprint_entry as fp


def make(d: Path, main_js="console.log(1)", boot_extra=""):
    (d / "main.dart.js").write_text(main_js, encoding="utf-8")
    (d / "flutter_bootstrap.js").write_text(
        'x={"mainJsPath":"main.dart.js"};' + boot_extra, encoding="utf-8")
    (d / "index.html").write_text(
        '<html><script src="flutter_bootstrap.js" async></script></html>', encoding="utf-8")


class FingerprintTest(unittest.TestCase):
    def test_apply_renames_and_rewrites_references(self):
        with tempfile.TemporaryDirectory() as t:
            d = Path(t)
            make(d)
            fp.apply(d)
            self.assertEqual(fp.check(d), [])
            self.assertFalse((d / "main.dart.js").exists())
            self.assertFalse((d / "flutter_bootstrap.js").exists())
            self.assertNotIn("?v=", (d / "index.html").read_text(encoding="utf-8"))

    def test_new_main_changes_every_name_up_the_chain(self):
        names = []
        for body in ("a", "b"):
            with tempfile.TemporaryDirectory() as t:
                d = Path(t)
                make(d, main_js=body)
                fp.apply(d)
                names.append(sorted(p.name for p in d.iterdir()))
        # main 内容变了：main 的名字变、引用它的 bootstrap 内容变，所以 bootstrap 的名字也变，index 才会带出新名。
        self.assertNotEqual(names[0], names[1])
        self.assertNotEqual(
            [n for n in names[0] if n.startswith("flutter_bootstrap")],
            [n for n in names[1] if n.startswith("flutter_bootstrap")])

    def test_same_content_same_names(self):
        outs = []
        for _ in range(2):
            with tempfile.TemporaryDirectory() as t:
                d = Path(t)
                make(d)
                fp.apply(d)
                outs.append(sorted(p.name for p in d.iterdir()))
        self.assertEqual(outs[0], outs[1])

    def test_check_catches_missing_file_and_old_name(self):
        with tempfile.TemporaryDirectory() as t:
            d = Path(t)
            make(d)
            fp.apply(d)
            main = next(d.glob("main.dart.*.js"))
            main.unlink()
            self.assertTrue(any("缺少 main.dart." in e for e in fp.check(d)))
        with tempfile.TemporaryDirectory() as t:
            d = Path(t)
            make(d)
            fp.apply(d)
            (d / "main.dart.js").write_text("old", encoding="utf-8")
            self.assertTrue(any("仍有无指纹的 main.dart.js" in e for e in fp.check(d)))

    def test_check_catches_content_changed_after_naming(self):
        with tempfile.TemporaryDirectory() as t:
            d = Path(t)
            make(d)
            fp.apply(d)
            next(d.glob("main.dart.*.js")).write_text("tampered", encoding="utf-8")
            self.assertTrue(any("指纹与内容不符" in e for e in fp.check(d)))

    def test_apply_fails_when_reference_missing(self):
        with tempfile.TemporaryDirectory() as t:
            d = Path(t)
            make(d)
            (d / "index.html").write_text("<html></html>", encoding="utf-8")
            with self.assertRaises(SystemExit):
                fp.apply(d)


if __name__ == "__main__":
    unittest.main()
