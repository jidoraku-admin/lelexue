import unittest

from auto_merge import classify, decide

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

    def test_not_clean_draft_workflows(self):
        b = ["审核通过 abcdef1"]
        self.assertFalse(decide(pr(mergeable_state="blocked"), [], b)[0])
        self.assertFalse(decide(pr(draft=True), [], b)[0])
        self.assertFalse(decide(pr(), [".github/workflows/a.yml"], b)[0])
        self.assertFalse(decide(pr(head={"ref": "main", "sha": SHA}), [], b)[0])


if __name__ == "__main__":
    unittest.main()
