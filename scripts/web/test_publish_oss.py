import tempfile
import unittest
from pathlib import Path

import publish_oss as p

ENV = dict(OSS_ACCESS_KEY_ID="id", OSS_ACCESS_KEY_SECRET="sec", OSS_BUCKET="b", OSS_ENDPOINT="oss.example.com")


class Resp:
    status = 200

    def __enter__(self):
        return self

    def __exit__(self, *a):
        return False


class T(unittest.TestCase):
    def setUp(self):
        self.t = tempfile.TemporaryDirectory()
        self.root = Path(self.t.name)
        names = ["index.html", "main.dart.js", "flutter_bootstrap.js", "_redirects", "assets/a.json",
                 "canvaskit/chromium.1a2b3c4d5e.js"] + ["%s/index.html" % s for s in p.SUBJECTS]
        for rel in names:
            f = self.root / rel
            f.parent.mkdir(parents=True, exist_ok=True)
            f.write_text("x")

    def tearDown(self):
        self.t.cleanup()

    def test_cache_policy(self):
        self.assertEqual(p.cache_control("index.html"), "no-cache")
        self.assertEqual(p.cache_control("math/index.html"), "no-cache")
        self.assertEqual(p.cache_control("canvaskit/chromium.1a2b3c4d5e.js"), p.IMMUTABLE)
        self.assertEqual(p.cache_control("main.dart.js"), p.SHORT)

    def test_plan_entry_last_and_no_redirects(self):
        keys = [i[1] for i in p.plan(self.root, "web")]
        self.assertNotIn("web/_redirects", keys)
        first = min(i for i, k in enumerate(keys) if k.endswith(("index.html", "bootstrap.js")))
        self.assertTrue(all(k.endswith(("index.html", "bootstrap.js")) for k in keys[first:]))

    def test_deep_links_do_not_404(self):
        for prefix in ("", "web"):
            keys = {i[1] for i in p.plan(self.root, prefix)}
            xml = p.website_xml(prefix)
            pre = prefix + "/" if prefix else ""
            for s in p.SUBJECTS:
                for path in ("/%s/" % s, "/%s/unit/3" % s, "/%s/practice/q/12" % s):
                    code, key = p.resolve(keys, xml, path, prefix)
                    self.assertEqual(code, 200, path)
                    self.assertEqual(key, "%s%s/index.html" % (pre, s), path)
            self.assertEqual(p.resolve(keys, xml, "/profile/me", prefix), (200, pre + "index.html"))
            self.assertEqual(p.resolve(keys, xml, "/main.dart.js", prefix)[1], pre + "main.dart.js")

    def test_dry_run_no_network_no_env(self):
        def boom(*a, **k):
            raise AssertionError("干跑不得联网")
        self.assertEqual(p.main([str(self.root)], env={}, opener=boom), 0)

    def test_upload_needs_env(self):
        self.assertEqual(p.main([str(self.root), "--upload"], env={}, opener=lambda *a, **k: Resp()), 1)

    def test_upload_order_headers_and_no_secret_leak(self):
        calls = []

        def op(req, timeout=0):
            calls.append(req)
            return Resp()
        self.assertEqual(p.main([str(self.root), "--upload"], env=ENV, opener=op), 0)
        urls = [c.full_url for c in calls]
        self.assertTrue(urls[-1].endswith("/?website"))
        self.assertTrue(urls[-2].endswith(("index.html", "bootstrap.js")))
        by = dict((c.full_url.rsplit("/", 1)[-1], c) for c in calls)
        self.assertEqual(by["main.dart.js"].get_header("Cache-control"), p.SHORT)
        self.assertNotIn("sec", "".join(urls))

    def test_bad_build_dir(self):
        (self.root / "math" / "index.html").unlink()
        self.assertEqual(p.main([str(self.root)], env={}), 1)


if __name__ == "__main__":
    unittest.main()
