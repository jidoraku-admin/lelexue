import unittest

import auto_merge
from auto_merge import checks_ok, classify, decide

SHA = "abcdef1234567890"


def pr(**kw):
    p = {"state": "open", "draft": False, "mergeable_state": "clean",
         "head": {"ref": "feat/x", "sha": SHA}}
    p.update(kw)
    return p


class AutoMergeTest(unittest.TestCase):
    def test_pass(self):
        self.assertEqual(decide(pr(), ["a.md"], ["审核通过 abcdef1"]), (True, "满足 0073 全部条件"))

    def test_old_head_conclusion_ignored(self):
        self.assertFalse(decide(pr(), [], ["审核通过 1111111"])[0])

    def test_fail_on_same_head(self):
        self.assertEqual(classify(["审核通过 abcdef1", "需修复 abcdef1"], SHA), "fail")
        self.assertEqual(classify(["审核不通过 abcdef1"], SHA), "fail")
        # 否定说法不算不通过（#2984）
        self.assertEqual(classify(["审核通过 abcdef1", "快速通道 abcdef1 审核通过，无需再修改"], SHA), "pass")
        self.assertEqual(classify(["abcdef1 需修改", "head abcdef1：审核通过。上一条「需修改」的两项已解决"], SHA), "pass")

    def test_later_pass_on_same_head_overrides_earlier_fail(self):
        b = ["不通过，已补改，新 head abcdef1，待重审", "abcdef1：审核通过"]
        self.assertEqual(classify(b, SHA), "pass")

    def test_not_clean_draft_workflows(self):
        b = ["审核通过 abcdef1"]
        self.assertFalse(decide(pr(mergeable_state="blocked"), [], b)[0])
        self.assertFalse(decide(pr(draft=True), [], b)[0])
        self.assertFalse(decide(pr(), [".github/workflows/a.yml"], b)[0])
        self.assertFalse(decide(pr(head={"ref": "main", "sha": SHA}), [], b)[0])

    def test_unstable_from_self_check_is_ignored(self):
        b = ["审核通过 abcdef1"]
        checks = [
            {"name": "科目循环（英语）", "status": "in_progress", "conclusion": None},
            {"name": "flutter", "status": "completed", "conclusion": "success"},
            {"name": "watchdog", "status": "completed", "conclusion": "skipped"},
        ]
        self.assertTrue(decide(pr(mergeable_state="unstable"), ["a.md"], b, checks, [])[0])

    def test_other_check_pending_or_failed(self):
        b = ["审核通过 abcdef1"]
        pending = [{"name": "flutter", "status": "in_progress", "conclusion": None}]
        failed = [{"name": "flutter", "status": "completed", "conclusion": "failure"}]
        ok, why = decide(pr(mergeable_state="unstable"), ["a.md"], b, pending, [])
        self.assertFalse(ok)
        self.assertIn("未完成", why)
        self.assertFalse(decide(pr(mergeable_state="unstable"), ["a.md"], b, failed, [])[0])

    def test_bad_mergeable_states(self):
        b = ["审核通过 abcdef1"]
        for st in ("dirty", "blocked", "behind", "unknown"):
            self.assertFalse(decide(pr(mergeable_state=st), ["a.md"], b)[0], st)

    def test_conclusion_line_wins_over_quoted_old_verdict(self):
        body = "检查 head sha：abcdef1。\n- 此前「暂不通过」的唯一原因已消除。\n结论：审核通过（abcdef1）。"
        self.assertEqual(classify([body], "abcdef1xyz"), "pass")
        body2 = "检查 head sha：abcdef1。\n- 测试通过。\n结论：不通过，需修改两处。"
        self.assertEqual(classify([body2], "abcdef1xyz"), "fail")

    def test_action_required(self):
        runs = [{"name": "PR Flutter 检查", "status": "completed", "conclusion": "action_required"}]
        self.assertFalse(checks_ok([], runs, ["apps/english/lib/a.dart"])[0])
        self.assertTrue(checks_ok([], runs, ["docs/planning/wbs-english.md"])[0])
        self.assertFalse(checks_ok([], runs, ["docs/planning/wbs-english.md", "a.md"])[0])


class FreezeTest(unittest.TestCase):
    import datetime as _d
    NOW = _d.datetime(2026, 12, 30, 19, 0, tzinfo=_d.timezone.utc)
    FZ = {"until": "2026-12-30T20:35:00Z", "allow_prs": [8860], "paths": ["apps/", "packages/shared/"]}

    def test_frozen_for_app_code(self):
        self.assertTrue(auto_merge.frozen({"number": 1}, ["apps/math/lib/a.dart"], self.NOW, self.FZ))

    def test_allow_pr_exempt(self):
        self.assertIsNone(auto_merge.frozen({"number": 8860}, ["apps/math/lib/a.dart"], self.NOW, self.FZ))

    def test_test_only_and_data_exempt_but_goldens_not(self):
        self.assertIsNone(auto_merge.frozen({"number": 1}, ["apps/math/test/a_test.dart", "apps/math/assets/q.json", "docs/x.md"], self.NOW, self.FZ))
        self.assertTrue(auto_merge.frozen({"number": 1}, ["apps/math/test/goldens/a.png"], self.NOW, self.FZ))

    def test_expired_lifts(self):
        import datetime
        later = datetime.datetime(2026, 12, 30, 21, 0, tzinfo=datetime.timezone.utc)
        self.assertIsNone(auto_merge.frozen({"number": 1}, ["apps/math/lib/a.dart"], later, self.FZ))

    def test_other_dirs_not_frozen(self):
        self.assertIsNone(auto_merge.frozen({"number": 1}, ["scripts/wbs/x.py", "docs/a.md"], self.NOW, self.FZ))


if __name__ == "__main__":
    unittest.main()
