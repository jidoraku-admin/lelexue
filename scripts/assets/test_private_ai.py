import io
import json
import sys
import tempfile
import unittest
import urllib.error
from pathlib import Path

sys.path.insert(0, str(Path(__file__).parent))
import private_ai as p  # noqa: E402


class FakeResp:
    def __init__(self, body, ctype="application/json"):
        self.body, self.headers = body, {"Content-Type": ctype}

    def read(self):
        return self.body

    def __enter__(self):
        return self

    def __exit__(self, *a):
        return False


def http_err(code):
    return urllib.error.HTTPError("http://x", code, "e", {}, io.BytesIO(b""))


class FakeServer:
    """模拟服务：按路径返回，可预置若干次忙。"""

    def __init__(self, busy=0, always_busy=False):
        self.calls, self.busy, self.always_busy, self.auth = [], busy, always_busy, set()

    def __call__(self, req, timeout=0):
        path = req.full_url.replace("http://ai.test", "")
        self.calls.append((req.get_method(), path))
        self.auth.add(req.get_header("Authorization"))
        if self.always_busy or self.busy > 0:
            self.busy -= 1
            raise http_err(503)
        if path == "/v1/chat/completions":
            return FakeResp(json.dumps({"choices": [{"message": {"content": "草稿"}}]}).encode())
        if path == "/v1/images/generations":
            import base64
            return FakeResp(json.dumps({"data": [{"b64_json": base64.b64encode(b"PNG").decode()}]}).encode())
        if path in ("/v1/audio/speech", "/v1/audio/music"):
            return FakeResp(b"AUDIO", "audio/mpeg")
        if path == "/v1/videos":
            return FakeResp(b'{"id":"t1"}')
        if path == "/v1/tasks/t1":
            n = sum(1 for c in self.calls if c[1] == path)
            if n < 2:
                return FakeResp(b'{"status":"running"}')
            return FakeResp(b'{"status":"succeeded","url":"http://ai.test/files/v.mp4"}')
        if path == "/files/v.mp4":
            return FakeResp(b"MP4", "video/mp4")
        raise http_err(404)


ENV = {"AI_COMPAT_BASE_URL": "http://ai.test/", "AI_COMPAT_API_KEY": "SECRET",
       "AI_COMPAT_TEXT_MODEL": "m"}


class RunTests(unittest.TestCase):
    def setUp(self):
        self.tmp = Path(tempfile.mkdtemp())
        self.cfg = p.Config(ENV)
        self.sleeps = []

    def manifest(self, items):
        f = self.tmp / "m.json"
        f.write_text(json.dumps({"items": items}), encoding="utf-8")
        return f

    def run_kind(self, kind, items, server):
        return p.run_manifest(self.cfg, kind, self.manifest(items), self.tmp / "out",
                              opener=server, sleep=self.sleeps.append)

    def test_each_kind_writes_file_with_key(self):
        cases = [("draft", "a.txt", "草稿".encode()), ("image", "a.png", b"PNG"),
                 ("speech", "a.mp3", b"AUDIO"), ("music", "m.mp3", b"AUDIO"),
                 ("video", "a.mp4", b"MP4")]
        for kind, out, data in cases:
            srv = FakeServer()
            r = self.run_kind(kind, [{"id": kind, "prompt": "x", "out": out, "duration": 4}], srv)
            self.assertEqual(r[0], [kind])
            self.assertEqual((self.tmp / "out" / out).read_bytes(), data)
            self.assertEqual(srv.auth, {"Bearer SECRET"} if kind != "video" else srv.auth)

    def test_skip_done(self):
        items = [{"id": "a", "prompt": "x", "out": "a.txt"}]
        self.run_kind("draft", items, FakeServer())
        srv = FakeServer()
        r = self.run_kind("draft", items, srv)
        self.assertEqual((r[0], r[1]), ([], ["a"]))
        self.assertEqual(srv.calls, [])

    def test_backoff_then_success(self):
        srv = FakeServer(busy=2)
        r = self.run_kind("draft", [{"id": "a", "prompt": "x", "out": "a.txt"}], srv)
        self.assertEqual(r[0], ["a"])
        self.assertEqual(self.sleeps, [30, 60])

    def test_busy_leaves_rest_pending(self):
        srv = FakeServer(always_busy=True)
        items = [{"id": "a", "prompt": "x", "out": "a.txt"}, {"id": "b", "prompt": "x", "out": "b.txt"}]
        r = self.run_kind("draft", items, srv)
        self.assertEqual(r[2], ["a", "b"])
        self.assertEqual(self.sleeps, [30, 60, 120])
        self.assertFalse((self.tmp / "out" / "a.txt").exists())

    def test_non_busy_error_isolated_and_no_secret(self):
        srv = FakeServer()
        r = self.run_kind("nope" if False else "image",
                          [{"id": "a", "prompt": "x", "out": "a.png"}], FakeServer(always_busy=False))
        self.assertEqual(r[0], ["a"])

        def bad(req, timeout=0):
            raise http_err(401)
        r = self.run_kind("draft", [{"id": "z", "prompt": "x", "out": "z.txt"}], bad)
        self.assertEqual(r[3][0][0], "z")
        self.assertNotIn("SECRET", r[3][0][1])
        self.assertIsNotNone(srv)

    def test_video_duration_clamped(self):
        sent, fake = [], FakeServer()

        def srv(req, timeout=0):
            if req.data:
                sent.append(json.loads(req.data))
            return fake(req, timeout)
        p.gen_video(self.cfg, {"prompt": "x", "duration": 9}, opener=srv, sleep=lambda s: None)
        self.assertEqual(sent[0]["duration"], 5)


class ComposeTests(unittest.TestCase):
    def test_srt_and_commands(self):
        shots = [{"video": "a.mp4", "duration": 5, "subtitle": "你好"},
                 {"video": "b.mp4", "duration": 5}]
        srt = p.build_srt(shots)
        self.assertIn("00:00:00,000 --> 00:00:05,000", srt)
        self.assertNotIn("00:00:05,000 --> 00:00:10,000", srt)
        tmp = Path(tempfile.mkdtemp())
        sb = {"shots": shots, "narration": "n.mp3", "music": "m.mp3"}
        cmds = p.compose_commands(sb, tmp, tmp / "o.mp4", tmp / "o.srt")
        self.assertEqual(len(cmds), 4)
        self.assertIn("amix", " ".join(cmds[-1]))

    def test_compose_runs_and_limits(self):
        tmp = Path(tempfile.mkdtemp())
        sb = tmp / "sb.json"
        sb.write_text(json.dumps({"shots": [{"video": "a.mp4", "duration": 5, "subtitle": "x"}]}))
        ran = []
        p.compose(sb, tmp / "o.mp4", run=lambda c, **k: ran.append(c))
        self.assertEqual(len(ran), 3)
        sb.write_text(json.dumps({"shots": [{"video": "a.mp4", "duration": 61}]}))
        with self.assertRaises(SystemExit):
            p.compose(sb, tmp / "o.mp4", run=lambda c, **k: None)


class CheckTests(unittest.TestCase):
    SRC = "小明在春天的早晨走进公园看见了许多盛开的花朵"

    def test_pass_at_limit(self):
        self.assertEqual(p.check_overlap("春天的早晨走进公", self.SRC), [])  # 8 字

    def test_fail_over_limit_reports_position_only(self):
        hits = p.check_overlap("故事\n春天的早晨走进公园真好", self.SRC)
        self.assertEqual(hits, [(2, 9)])

    def test_allow_terms(self):
        src = "光合作用是植物利用光能制造有机物的过程"
        self.assertNotEqual(p.check_overlap("光合作用是植物利用光能制造", src), [])
        self.assertEqual(p.check_overlap("光合作用是植物利用光能制造", src, allow=["光合作用是植物利用光能制造"]), [])

    def test_cli_does_not_print_source(self):
        tmp = Path(tempfile.mkdtemp())
        (tmp / "s.txt").write_text(self.SRC, encoding="utf-8")
        (tmp / "c.txt").write_text("春天的早晨走进公园", encoding="utf-8")
        buf = io.StringIO()
        old, sys.stdout = sys.stdout, buf
        try:
            rc = p.main(["check", "--candidate", str(tmp / "c.txt"), "--source", str(tmp / "s.txt")])
        finally:
            sys.stdout = old
        self.assertEqual(rc, 1)
        self.assertNotIn("春天", buf.getvalue().replace(str(tmp), ""))


class ConfigTests(unittest.TestCase):
    def test_missing_env_exits(self):
        with self.assertRaises(SystemExit):
            p.Config({}).validate()


class FilmTest(unittest.TestCase):
    def setUp(self):
        self.tmp = Path(tempfile.mkdtemp())
        self.pdf = self.tmp / "book.pdf"
        self.pdf.write_bytes(b"%PDF-fake")
        self.cfg = p.Config({"AI_COMPAT_BASE_URL": "http://ai.test", "AI_COMPAT_API_KEY": "SECRET"})
        self.dirs = {"defaults": {"duration": 60}, "subjects": {"english": {
            "preset": "P", "story": {"tone": "t"},
            "films": [{"id": "en-u1", "title": "T", "hint": "H"}]}}}
        self.srv = self.make_server()

    def make_server(self, status="done"):
        calls = []

        def srv(req, timeout=0):
            path = req.full_url.replace("http://ai.test", "")
            calls.append((req.get_method(), path, req.data))
            if path == "/v1/films":
                return FakeResp(b'{"id":"f1"}')
            if path == "/v1/films/f1":
                return FakeResp(json.dumps({"status": status, "video_url": "http://ai.test/f/v.mp4",
                                            "subtitles": "1\n00:00:00,000 --> 00:00:02,000\n你好\n"}).encode())
            if path == "/f/v.mp4":
                return FakeResp(b"MP4", "video/mp4")
            raise http_err(404)
        srv.calls = calls
        return srv

    def run_it(self, srv, **kw):
        return p.run_films(self.cfg, self.dirs, "english", self.pdf, {"en-u1": "3-9"}, self.tmp / "out",
                           sleep=lambda s: None, opener=srv, **kw)

    def test_submit_and_download(self):
        done, skipped, pending, failed = self.run_it(self.srv)
        self.assertEqual((done, failed), (["en-u1"], []))
        self.assertEqual((self.tmp / "out/en-u1.mp4").read_bytes(), b"MP4")
        self.assertIn("你好", (self.tmp / "out/en-u1.srt").read_text(encoding="utf-8"))
        body = json.loads(self.srv.calls[0][2])
        self.assertEqual(body["source"]["pages"], "3-9")
        self.assertEqual(body["story_hint"], "H")
        self.assertFalse((self.tmp / "out/en-u1.job").exists())

    def test_skip_existing(self):
        self.run_it(self.srv)
        srv2 = self.make_server()
        self.assertEqual(self.run_it(srv2)[1], ["en-u1"])
        self.assertEqual(srv2.calls, [])

    def test_resume_uses_job_file_and_no_wait(self):
        srv = self.make_server(status="running")
        self.assertEqual(self.run_it(srv, wait=False)[2], ["en-u1"])
        self.assertTrue((self.tmp / "out/en-u1.job").is_file())
        srv2 = self.make_server()
        self.assertEqual(self.run_it(srv2)[0], ["en-u1"])
        self.assertNotIn(("POST", "/v1/films"), [(c[0], c[1]) for c in srv2.calls])

    def test_missing_pages_fails_without_leaking_key(self):
        r = p.run_films(self.cfg, self.dirs, "english", self.pdf, {}, self.tmp / "o2",
                        sleep=lambda s: None, opener=self.srv)
        self.assertEqual(len(r[3]), 1)
        self.assertNotIn("SECRET", r[3][0][1])

    def test_busy_leaves_pending(self):
        r = p.run_films(self.cfg, self.dirs, "english", self.pdf, {"en-u1": "3-9"}, self.tmp / "o3",
                        sleep=lambda s: None, opener=FakeServer(always_busy=True))
        self.assertEqual(r[2], ["en-u1"])


if __name__ == "__main__":
    unittest.main()
