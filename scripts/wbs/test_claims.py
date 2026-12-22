import os, sys, unittest
sys.path.insert(0, os.path.dirname(__file__))
import claimable


class ActiveClaimsTest(unittest.TestCase):
    def test_open_claim_holds_row(self):
        issues = [("2026-12-22T01:43:35Z", "EN-T-319 练习游戏重做实现（EN-T-319）")]
        self.assertEqual(claimable.active_claims(issues, {}), {"EN-T-319"})

    def test_merge_after_claim_releases_row(self):
        issues = [("2026-12-22T01:43:35Z", "EN-T-319 练习游戏重做实现（EN-T-319）")]
        merged = {"EN-T-319": "2026-12-22T02:30:00Z"}
        self.assertEqual(claimable.active_claims(issues, merged), set())

    def test_merge_before_claim_does_not_release(self):
        issues = [("2026-12-22T05:00:00Z", "EN-T-319 练习游戏重做实现（EN-T-319）")]
        merged = {"EN-T-319": "2026-12-22T02:30:00Z"}
        self.assertEqual(claimable.active_claims(issues, merged), {"EN-T-319"})

    def test_title_row_regex(self):
        ids = claimable.ROW_IN_TITLE.findall("feat(english): EN-T-319 R1 词卡拖拼（Refs #4171）")
        self.assertIn("EN-T-319", ids)


if __name__ == "__main__":
    unittest.main()
