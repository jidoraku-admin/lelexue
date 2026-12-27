import unittest
import os
import sys
import subprocess

# 添加当前目录到路径，以便导入 check_u02
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))

from check_u02 import evaluate, check_item, judge

class TestEvaluate(unittest.TestCase):
    def test_simple_addition(self):
        self.assertEqual(evaluate("1 + 2"), 3)

    def test_simple_subtraction(self):
        self.assertEqual(evaluate("5 - 3"), 2)

    def test_simple_multiplication(self):
        self.assertEqual(evaluate("4 × 6"), 24)

    def test_simple_division(self):
        self.assertEqual(evaluate("10 ÷ 2"), 5)

    def test_precedence(self):
        self.assertEqual(evaluate("2 + 3 × 4"), 14)

    def test_brackets(self):
        self.assertEqual(evaluate("(2 + 3) × 4"), 20)

    def test_complex_expression(self):
        self.assertEqual(evaluate("10 - 2 × 3 + 4 ÷ 2"), 8)

    def test_empty_expression(self):
        with self.assertRaises(ValueError):
            evaluate("")

    def test_invalid_chars(self):
        with self.assertRaises(ValueError):
            evaluate("1 + 2 * 3")

    def test_mismatched_brackets(self):
        with self.assertRaises(ValueError):
            evaluate("(1 + 2")

    def test_consecutive_operators(self):
        with self.assertRaises(ValueError):
            evaluate("1 ++ 2")

    def test_starts_with_operator(self):
        with self.assertRaises(ValueError):
            evaluate("+ 1 + 2")

    def test_ends_with_operator(self):
        with self.assertRaises(ValueError):
            evaluate("1 + 2 +")

    def test_division_by_zero(self):
        with self.assertRaises(ValueError):
            evaluate("1 ÷ 0")

    def test_non_integer_division(self):
        with self.assertRaises(ValueError):
            evaluate("5 ÷ 2")

    def test_invalid_expression(self):
        with self.assertRaises(ValueError):
            evaluate("1 + 2 3")

    def test_nested_brackets(self):
        self.assertEqual(evaluate("((1 + 2) × 3)"), 9)

class TestCheckItem(unittest.TestCase):
    def test_compute_question_correct(self):
        item = {
            "id": "math.g3.v1.u02.p001",
            "subject": "math", "stage": "primary", "grade": 3, "volume": 1, "unit": "u02",
            "knowledgePoints": ["math.g3.v1.u02.k001"],
            "itemType": "math.observe_choice",
            "difficulty": 1,
            "stem": {"text": "算一算：9 + 4 × 6 = ？"},
            "options": [{"text": "78"}, {"text": "19"}, {"text": "33"}],
            "answer": {"kind": "choice", "index": 2},
            "params": {"hint": "视视：有乘法，先看乘法。", "expression": "9 + 4 × 6"},
            "explanation": {"text": "先算乘法 4 × 6 = 24，再算 9 + 24 = 33。"},
            "source": {"origin": "original", "reference": "人教版三年级上册第 2 单元 混合运算（概括，不入库原文）", "generator": "program"},
            "authored_by": "ai",
            "version": 1,
            "status": "draft"
        }
        problems = check_item(item)
        self.assertEqual(problems, [])

    def test_compute_question_wrong_answer(self):
        item = {
            "id": "math.g3.v1.u02.p001",
            "subject": "math", "stage": "primary", "grade": 3, "volume": 1, "unit": "u02",
            "knowledgePoints": ["math.g3.v1.u02.k001"],
            "itemType": "math.observe_choice",
            "difficulty": 1,
            "stem": {"text": "算一算：9 + 4 × 6 = ？"},
            "options": [{"text": "78"}, {"text": "19"}, {"text": "33"}],
            "answer": {"kind": "choice", "index": 0},
            "params": {"hint": "视视：有乘法，先看乘法。", "expression": "9 + 4 × 6"},
            "explanation": {"text": "先算乘法 4 × 6 = 24，再算 9 + 24 = 33。"},
            "source": {"origin": "original", "reference": "人教版三年级上册第 2 单元 混合运算（概括，不入库原文）", "generator": "program"},
            "authored_by": "ai",
            "version": 1,
            "status": "draft"
        }
        problems = check_item(item)
        self.assertIn("Answer index does not match correct result", problems)

    def test_compare_question_correct(self):
        item = {
            "id": "math.g3.v1.u02.p002",
            "subject": "math", "stage": "primary", "grade": 3, "volume": 1, "unit": "u02",
            "knowledgePoints": ["math.g3.v1.u02.k010"],
            "itemType": "math.observe_choice",
            "difficulty": 1,
            "stem": {"text": "在 ○ 里填 >、<、=：7 + 3 × 2 ○ (7 + 3) × 2"},
            "options": [{"text": "="}, {"text": "<"}, {"text": ">"}],
            "answer": {"kind": "choice", "index": 1},
            "params": {"hint": "视视：先算出两边的结果。", "left": "7 + 3 × 2", "right": "(7 + 3) × 2"},
            "explanation": {"text": "7 + 3 × 2 = 13，(7 + 3) × 2 = 20，13 < 20。"},
            "source": {"origin": "original", "reference": "人教版三年级上册第 2 单元 混合运算（概括，不入库原文）", "generator": "program"},
            "authored_by": "ai",
            "version": 1,
            "status": "draft"
        }
        problems = check_item(item)
        self.assertEqual(problems, [])

    def test_compare_question_wrong_answer(self):
        item = {
            "id": "math.g3.v1.u02.p002",
            "subject": "math", "stage": "primary", "grade": 3, "volume": 1, "unit": "u02",
            "knowledgePoints": ["math.g3.v1.u02.k010"],
            "itemType": "math.observe_choice",
            "difficulty": 1,
            "stem": {"text": "在 ○ 里填 >、<、=：7 + 3 × 2 ○ (7 + 3) × 2"},
            "options": [{"text": "="}, {"text": "<"}, {"text": ">"}],
            "answer": {"kind": "choice", "index": 2},
            "params": {"hint": "视视：先算出两边的结果。", "left": "7 + 3 × 2", "right": "(7 + 3) × 2"},
            "explanation": {"text": "7 + 3 × 2 = 13，(7 + 3) × 2 = 20，13 < 20。"},
            "source": {"origin": "original", "reference": "人教版三年级上册第 2 单元 混合运算（概括，不入库原文）", "generator": "program"},
            "authored_by": "ai",
            "version": 1,
            "status": "draft"
        }
        problems = check_item(item)
        self.assertIn("Answer index does not match correct comparison symbol", problems)

    def test_range_check(self):
        item = {
            "id": "math.g3.v1.u02.p001",
            "subject": "math", "stage": "primary", "grade": 3, "volume": 1, "unit": "u02",
            "knowledgePoints": ["math.g3.v1.u02.k001"],
            "itemType": "math.observe_choice",
            "difficulty": 1,
            "stem": {"text": "算一算：95 + 9 − 8 = ？"},
            "options": [{"text": "96"}, {"text": "90"}, {"text": "94"}],
            "answer": {"kind": "choice", "index": 0},
            "params": {"hint": "视视：有乘法，先看乘法。", "expression": "95 + 9 − 8"},
            "explanation": {"text": "先算加法 95 + 9 = 104，再算 104 − 8 = 96。"},
            "source": {"origin": "original", "reference": "人教版三年级上册第 2 单元 混合运算（概括，不入库原文）", "generator": "program"},
            "authored_by": "ai",
            "version": 1,
            "status": "draft"
        }
        problems = check_item(item)
        self.assertIn("Step 95 + 9 = 104 is out of range [0, 100]", problems)

    def test_explanation_wrong_step(self):
        item = {
            "id": "math.g3.v1.u02.p001",
            "subject": "math", "stage": "primary", "grade": 3, "volume": 1, "unit": "u02",
            "knowledgePoints": ["math.g3.v1.u02.k001"],
            "itemType": "math.observe_choice",
            "difficulty": 1,
            "stem": {"text": "算一算：4 + 5 × 6 = ？"},
            "options": [{"text": "34"}, {"text": "54"}, {"text": "60"}],
            "answer": {"kind": "choice", "index": 0},
            "params": {"hint": "视视：有乘法，先看乘法。", "expression": "4 + 5 × 6"},
            "explanation": {"text": "先算乘法 5 × 6 = 30，再算 4 + 30 = 34。"},
            "source": {"origin": "original", "reference": "人教版三年级上册第 2 单元 混合运算（概括，不入库原文）", "generator": "program"},
            "authored_by": "ai",
            "version": 1,
            "status": "draft"
        }
        problems = check_item(item)
        self.assertEqual(problems, [])

    def test_explanation_wrong_step_incorrect(self):
        item = {
            "id": "math.g3.v1.u02.p001",
            "subject": "math", "stage": "primary", "grade": 3, "volume": 1, "unit": "u02",
            "knowledgePoints": ["math.g3.v1.u02.k001"],
            "itemType": "math.observe_choice",
            "difficulty": 1,
            "stem": {"text": "算一算：4 + 5 × 6 = ？"},
            "options": [{"text": "34"}, {"text": "54"}, {"text": "60"}],
            "answer": {"kind": "choice", "index": 0},
            "params": {"hint": "视视：有乘法，先看乘法。", "expression": "4 + 5 × 6"},
            "explanation": {"text": "先算乘法 5 × 6 = 30，再算 4 + 30 = 35。"}, # 错误的步骤
            "source": {"origin": "original", "reference": "人教版三年级上册第 2 单元 混合运算（概括，不入库原文）", "generator": "program"},
            "authored_by": "ai",
            "version": 1,
            "status": "draft"
        }
        problems = check_item(item)
        self.assertIn("Explanation step 4 + 30 = 35 is incorrect", problems)

class TestJudge(unittest.TestCase):
    def test_judge_correct(self):
        item = {
            "id": "math.g3.v1.u02.p001",
            "subject": "math", "stage": "primary", "grade": 3, "volume": 1, "unit": "u02",
            "knowledgePoints": ["math.g3.v1.u02.k001"],
            "itemType": "math.observe_choice",
            "difficulty": 1,
            "stem": {"text": "算一算：9 + 4 × 6 = ？"},
            "options": [{"text": "78"}, {"text": "19"}, {"text": "33"}],
            "answer": {"kind": "choice", "index": 2},
            "params": {"hint": "视视：有乘法，先看乘法。", "expression": "9 + 4 × 6"},
            "explanation": {"text": "先算乘法 4 × 6 = 24，再算 9 + 24 = 33。"},
            "source": {"origin": "original", "reference": "人教版三年级上册第 2 单元 混合运算（概括，不入库原文）", "generator": "program"},
            "authored_by": "ai",
            "version": 1,
            "status": "draft"
        }
        self.assertTrue(judge(item, 2))
        self.assertFalse(judge(item, 0))
        self.assertFalse(judge(item, 3))
        self.assertFalse(judge(item, -1))
        self.assertFalse(judge(item, "invalid"))
        self.assertFalse(judge(item, None))

class TestIntegration(unittest.TestCase):
    def test_generate_and_check(self):
        # 尝试生成题目并检查
        try:
            result = subprocess.run([
                sys.executable, 'gen_u02.py', '--count', '200', '--seed', '1', '--out', 'test_items.json'
            ], cwd=os.path.dirname(os.path.abspath(__file__)), capture_output=True, text=True, timeout=30)
            if result.returncode != 0:
                self.fail(f"gen_u02.py failed with return code {result.returncode}: {result.stderr}")
            
            # 检查生成的题目
            result = subprocess.run([
                sys.executable, 'check_u02.py', 'test_items.json'
            ], cwd=os.path.dirname(os.path.abspath(__file__)), capture_output=True, text=True, timeout=30)
            if result.returncode != 0:
                self.fail(f"check_u02.py failed with return code {result.returncode}: {result.stderr}")
            
            # 清理生成的文件
            os.remove('test_items.json')
        except FileNotFoundError:
            self.skipTest("gen_u02.py not found, skipping integration test")
        except subprocess.TimeoutExpired:
            self.fail("Timeout while running gen_u02.py or check_u02.py")

if __name__ == '__main__':
    unittest.main()
