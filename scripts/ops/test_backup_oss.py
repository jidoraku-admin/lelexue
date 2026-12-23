import os
import subprocess
import sys
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import backup_oss  # noqa: E402

SH = Path(__file__).resolve().parent / "backup_db.sh"
ENV = {"OSS_ACCESS_KEY_ID": "AKID", "OSS_ACCESS_KEY_SECRET": "SECRETVALUE", "OSS_BUCKET": "b", "OSS_ENDPOINT": "e.example.com"}


class FakeResp:
    status = 200

    def __init__(self, body=b"data"):
        self.body = body

    def __enter__(self):
        return self

    def __exit__(self, *a):
        return False

    def read(self):
        return self.body


class BackupOssTest(unittest.TestCase):
    def test_lifecycle_xml_30_days(self):
        x = backup_oss.lifecycle_xml("db-backup/", 30)
        self.assertIn("<Days>30</Days>", x)
        self.assertIn("<Prefix>db-backup/</Prefix>", x)

    def test_put_signs_and_never_prints_secret(self):
        seen = []

        def opener(req, timeout=0):
            seen.append(req)
            return FakeResp()

        import tempfile
        with tempfile.NamedTemporaryFile(suffix=".gz") as f:
            f.write(b"x")
            f.flush()
            self.assertEqual(backup_oss.main(["put", f.name, "db-backup/a.sql.gz"], ENV, opener), 0)
        req = seen[0]
        self.assertEqual(req.get_method(), "PUT")
        self.assertTrue(req.get_header("Authorization").startswith("OSS AKID:"))
        self.assertNotIn("SECRETVALUE", req.get_header("Authorization"))

    def test_failure_prints_only_type(self):
        def opener(req, timeout=0):
            raise OSError("https://SECRETVALUE leak")

        import io
        import contextlib
        err = io.StringIO()
        with contextlib.redirect_stderr(err):
            self.assertEqual(backup_oss.main(["get", "k", "/tmp/_x"], ENV, opener), 1)
        self.assertNotIn("SECRETVALUE", err.getvalue())
        self.assertIn("OSError", err.getvalue())

    def test_missing_env(self):
        self.assertEqual(backup_oss.main(["get", "k", "/tmp/_x"], {}, None), 1)


class DryRunTest(unittest.TestCase):
    def run_sh(self, *args, **env):
        e = {"PATH": os.environ["PATH"], **env}
        return subprocess.run(["bash", str(SH), *args], env=e, capture_output=True, text=True)

    def test_dry_run_lists_plan_without_connecting(self):
        r = self.run_sh("backup", "--set-lifecycle", BACKUP_DBS="identity,dp", MYSQL_PWD="PWSECRET")
        self.assertEqual(r.returncode, 0, r.stderr)
        self.assertIn("identity-", r.stdout)
        self.assertIn("dp-", r.stdout)
        self.assertIn("<Days>30</Days>", r.stdout)
        self.assertNotIn("PWSECRET", r.stdout + r.stderr)

    def test_restore_dry_run(self):
        r = self.run_sh("restore", "--from-file", "x.sql.gz", BACKUP_DBS="identity")
        self.assertEqual(r.returncode, 0, r.stderr)
        self.assertIn("须为空库", r.stdout)

    def test_requires_dbs(self):
        self.assertNotEqual(self.run_sh("backup").returncode, 0)


if __name__ == "__main__":
    unittest.main()
