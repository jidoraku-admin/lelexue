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


if __name__ == "__main__":
    unittest.main()
