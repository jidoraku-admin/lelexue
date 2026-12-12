import unittest

from claimable import start_gate_blocked

U2 = {"第二单元"}


class StartGateTest(unittest.TestCase):
    def test_no_gate(self):
        self.assertFalse(start_gate_blocked("PH-202、PH-203；0025", set()))

    def test_unit_started_unblocks(self):
        t = "PH-202、PH-203；0025；开工条件：第二单元开工决定（0030 第 6 条）；PH-202、PH-203 完成 未做；未定稿"
        self.assertFalse(start_gate_blocked(t, U2))  # PH-204
        self.assertTrue(start_gate_blocked(t, set()))
        self.assertFalse(start_gate_blocked("0025 开工决定；开工条件：第二单元开工决定（0030 第 6 条）", U2))  # PH-302

    def test_other_unit_still_blocked(self):
        self.assertTrue(start_gate_blocked("开工条件：第三单元开工决定（0030 第 6 条）", U2))  # PH-303
        self.assertTrue(start_gate_blocked("开工条件：第二单元开工决定；第三单元开工决定", U2))

    def test_hard_gates_stay_blocked(self):
        self.assertTrue(start_gate_blocked("开工条件：S-20、S-21 为后续；第二单元开工决定", U2))  # PH-W2
        self.assertTrue(start_gate_blocked("开工条件：0030 第 5 条", U2))  # PH-X03
        self.assertTrue(start_gate_blocked("开工条件：第一章 stage:acceptance 通过 未做；待总监裁定（依赖 PH-201，PH-201 为冻结项）", U2))  # PH-117

    def test_gate_without_unit_stays_blocked(self):
        self.assertTrue(start_gate_blocked("开工条件：第一章 stage:acceptance 通过", U2))



class ReviewTargetRowsTest(unittest.TestCase):
    def test_fallbacks(self):
        from review_dispatch import review_target_rows
        rows = {
            "MA-01": {"lane": "数学-01", "title": "x", "status": "已完成"},
            "MA-12-b": {"lane": "数学-20", "title": "y", "status": "已完成"},
            "MA-08": {"lane": "数学-08", "title": "z", "status": "进行中"},
        }
        rv = lambda t: {"lane": "数学-47", "title": t, "status": "待审"}
        self.assertEqual(review_target_rows(rv("MA-08 产出审核"), "数学-08", rows), [rows["MA-08"]])
        self.assertEqual(review_target_rows(rv("MA-12-b 产出审核"), "MA-12-b", rows), [rows["MA-12-b"]])
        self.assertEqual(review_target_rows(rv("MA-01 产出审核（0032）"), "数学-9001", rows), [rows["MA-01"]])
        self.assertEqual(review_target_rows(rv("其他"), "数学-9999", rows), [])



class EffectiveDoneTest(unittest.TestCase):
    def test_not_started_with_merged_pr_is_not_done(self):
        import claimable
        orig = claimable.pr_merged
        claimable.pr_merged = lambda n: True
        try:
            self.assertFalse(claimable.effective_done({"status": "未开始（依 S-10-b，PR #1333 进行中）"}))
            self.assertFalse(claimable.effective_done({"status": "未做（PR #1 草稿）"}))
            self.assertTrue(claimable.effective_done({"status": "在审（PR #1）"}))
            self.assertTrue(claimable.effective_done({"status": "已完成（审核结论见 #6）"}))
        finally:
            claimable.pr_merged = orig




class MutualWaitTest(unittest.TestCase):
    """被审行「进行中…待 <审核行> 定稿」时，对该审核行视为已交付（互等解锁）。"""

    def test_done_for(self):
        from review_dispatch import done_for
        x = {"status": "进行中（PR #2244；设计稿，待 PH-RV-66 定稿）"}
        self.assertTrue(done_for(x, "PH-RV-66"))
        self.assertFalse(done_for(x, "PH-RV-6"))
        self.assertFalse(done_for(x, "PH-RV-67"))
        self.assertFalse(done_for({"status": "进行中（待 PH-RV-66 定稿；已退回）"}, "PH-RV-66"))
        self.assertFalse(done_for({"status": "未开始（待 PH-RV-66）"}, "PH-RV-66"))
        self.assertTrue(done_for({"status": "进行中（PR #2251；回归核对通过，待总监验收）"}, "PH-RV-74"))

    def test_review_target_excludes_self(self):
        from review_dispatch import review_target_rows
        rv = {"lane": "共通-115", "title": "审核 S-44-03 产出", "status": "待审"}
        dev = {"lane": "共通-115", "title": "执行入口", "status": "已完成"}
        rows = {"S-43-50": rv, "S-44-03": dev}
        self.assertEqual(review_target_rows(rv, "共通-115", rows), [dev])


if __name__ == "__main__":
    unittest.main()
