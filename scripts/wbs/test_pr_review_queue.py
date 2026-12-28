import unittest
from unittest import mock

import pr_review_queue as q


class VerdictTest(unittest.TestCase):
    def test_conclusive_verdict_counts(self):
        self.assertTrue(q.has_verdict(["head abc1234：审核通过"], "abc1234ffff"))

    def test_wait_ci_verdict_does_not_count(self):
        self.assertFalse(q.has_verdict(["head abc1234：需修改（待 CI）"], "abc1234ffff"))
        self.assertFalse(q.has_verdict(["head abc1234：需修改（待CI）"], "abc1234ffff"))

    def test_other_head_does_not_count(self):
        self.assertFalse(q.has_verdict(["head 9999999：审核通过"], "abc1234ffff"))


class SubjectFromFilesTest(unittest.TestCase):
    def test_single_subject_paths(self):
        self.assertEqual(q.subject_from_files(["apps/chemistry/lib/a.dart", "docs/planning/wbs-chemistry.md"]), "chemistry")
        self.assertEqual(q.subject_from_files(["apps/english/assets/x.json", "docs/data/english-film-manifest.json"]), "english")

    def test_cross_subject_or_shared_goes_shared(self):
        self.assertEqual(q.subject_from_files(["apps/english/a.dart", "apps/math/b.dart"]), "shared")
        self.assertEqual(q.subject_from_files(["apps/english/a.dart", "docs/planning/wbs-shared.md"]), "shared")
        self.assertEqual(q.subject_from_files(["packages/shared/x.dart"]), "shared")

    def test_prefix_match(self):
        kp = [("english", "feat/english-")]
        self.assertTrue(q.matches_prefix("feat/english-x", kp))
        self.assertTrue(q.matches_prefix("bot/english-x", kp))
        self.assertFalse(q.matches_prefix("claude/english-x", kp))


class CiPendingTest(unittest.TestCase):
    def _run(self, outs):
        it = iter(outs)

        def fake(cmd, **kw):
            return mock.Mock(stdout=next(it))
        with mock.patch.object(q.subprocess, "run", side_effect=fake):
            return q.ci_pending("abc1234ffff")

    def test_flutter_in_progress(self):
        self.assertTrue(self._run(["in_progress"]))

    def test_flutter_completed_no_pending_run(self):
        self.assertFalse(self._run(["completed", "0"]))

    def test_check_not_created_but_run_queued(self):
        self.assertTrue(self._run(["", "1"]))

    def test_api_error_falls_back_to_enqueue(self):
        with mock.patch.object(q.subprocess, "run", side_effect=RuntimeError("x")):
            self.assertFalse(q.ci_pending("abc1234ffff"))


if __name__ == "__main__":
    unittest.main()
