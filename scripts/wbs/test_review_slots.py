import unittest

from claimable import match_inflight
from review_slots import levels, pick_rows, plan

BASE = {"shared": 1, "data-platform": 1, "english": 1, "math": 1, "chinese": 3, "physics": 2, "chemistry": 2}


def pend(**kw):
    return {k: [f"{k}-RV-{i:02d}" for i in range(kw.get(k, 0))] for k in BASE}


class LevelsTest(unittest.TestCase):
    def test_shrink_order(self):
        lv = levels(BASE)
        self.assertEqual(sum(lv[0].values()), 11)
        # 先语文降到 2（化学起点已是 2），再逐科降到 1
        self.assertEqual((lv[1]["chinese"], lv[1]["chemistry"], lv[1]["physics"]), (2, 2, 2))
        self.assertEqual((lv[2]["chinese"], lv[2]["chemistry"], lv[2]["physics"]), (2, 2, 1))
        self.assertEqual(set(lv[-1].values()), {1})  # 最后每科 1
        self.assertEqual(sum(lv[-1].values()), 7)


class PlanTest(unittest.TestCase):
    def test_start_at_base_when_idle(self):
        t, mode = plan(BASE, pend(chinese=36, chemistry=22, physics=15, shared=1), {}, 2, 0, 20, None)
        self.assertEqual(mode, "grow")
        self.assertEqual((t["chinese"], t["chemistry"], t["physics"], t["shared"]), (3, 2, 2, 1))
        self.assertEqual(t["math"], 0)  # 没有待审行不占槽

    def test_grow_one_per_round_proportional(self):
        running = {"chinese": {"a", "b", "c"}, "physics": {"x", "y"}}
        t, _ = plan(BASE, pend(chinese=36, physics=2), running, 5, 0, 20, None)
        self.assertEqual(t["chinese"], 4)  # 每轮最多 +1
        self.assertEqual(t["physics"], 2)  # 不超过待审行数（2 行均在运行）

    def test_no_grow_when_no_spare(self):
        running = {"chinese": {"a", "b", "c"}}
        # 进行中 15 个作业，上限 20 − 4 = 16：余量只够起点
        t, _ = plan(BASE, pend(chinese=36), running, 15, 0, 20, None)
        self.assertEqual(t["chinese"], 3)

    def test_queue_reclaims_extras(self):
        running = {"chinese": {"a", "b", "c", "d", "e"}}
        t, mode = plan(BASE, pend(chinese=36, chemistry=22, physics=15), running, 10, 1, 20, None)
        self.assertIn(mode, ("hold", "shrink"))
        self.assertLessEqual(t["chinese"], 3)

    def test_near_cap_shrinks_stepwise(self):
        p = pend(chinese=36, chemistry=22, physics=15, shared=1, english=1, math=1, **{"data-platform": 1})
        # 上限 20，进行中 16（其中审核 0）→ 预算 0，降到每科 1
        t, mode = plan(BASE, p, {}, 16, 0, 20, None)
        self.assertEqual(mode, "shrink")
        self.assertEqual(set(t.values()), {1})
        # 上限 30，进行中 26（其中审核 10）→ 审核预算 10：收回语文第 3 槽，其余起点
        running = {"chinese": {f"c{i}" for i in range(4)}, "chemistry": {"h1", "h2", "h3"}, "physics": {"p1", "p2", "p3"}}
        t, _ = plan(BASE, p, running, 26, 0, 30, None)
        self.assertEqual((t["chinese"], t["chemistry"], t["physics"]), (2, 2, 2))

    def test_ratelimit(self):
        p = pend(chinese=36)
        t, _ = plan(BASE, p, {}, 0, 0, 20, 5)  # 15 分钟内限流：每科 1
        self.assertEqual(t["chinese"], 1)
        t, _ = plan(BASE, p, {}, 0, 0, 20, 40)  # 1 小时内限流：不加槽
        self.assertEqual(t["chinese"], 3)

    def test_cap_variable(self):
        running = {"chinese": {"a", "b", "c"}}
        t, _ = plan(BASE, pend(chinese=36), running, 45, 0, 60, None)  # Team 60：仍有余量
        self.assertEqual(t["chinese"], 4)


class PickTest(unittest.TestCase):
    def test_one_slot_per_row(self):
        self.assertEqual(pick_rows(["A", "B", "C", "D"], {"B"}, 2), ["A", "C"])
        self.assertEqual(pick_rows(["A"], set(), -1), [])


class InflightTest(unittest.TestCase):
    def test_match(self):
        prs = [{"number": 1849, "title": "feat(english): EN-T-018 开场页", "ref": "feat/english-EN-T-018-opening-page-1235"},
               {"number": 1876, "title": "wbs(chemistry): C-RV-03 状态回写", "ref": "feat/chemistry-C-RV-03"}]
        hit = match_inflight(prs, ["EN-T-018", "EN-T-01", "C-RV-03", "C-RV-30", "EN-T-019"])
        self.assertEqual(hit, {"EN-T-018": 1849, "C-RV-03": 1876})



class StaleQueueTest(unittest.TestCase):
    def test_stale(self):
        import datetime as dt
        from review_slots import stale
        now = dt.datetime(2026, 12, 11, 19, 0, tzinfo=dt.timezone.utc)
        self.assertTrue(stale({"created_at": "2026-12-10T07:30:45Z"}, now))
        self.assertFalse(stale({"created_at": "2026-12-11T18:30:00Z"}, now))
        self.assertFalse(stale({}, now))


if __name__ == "__main__":
    unittest.main()
