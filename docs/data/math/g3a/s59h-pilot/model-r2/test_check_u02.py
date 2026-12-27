#!/usr/bin/env python3

import unittest
import json
import os
import subprocess
import tempfile
import sys

# 导入需要测试的模块
from check_u02 import evaluate, check_item, judge, step_by_step_eval

class TestEvaluate(unittest.TestCase):
    def test_basic_operations(self):
        self.assertEqual(evaluate("1 + 2"), 3)
        self.assertEqual(evaluate("5 - 3"), 2)
        self.assertEqual(evaluate("4 * 6"), 24)
        self.assertEqual(evaluate("8 / 2"), 4)

    def test_precedence(self):
        self.assertEqual(evaluate("1 + 2 * 3"), 7)
        self.assertEqual(evaluate("10 - 6 / 2"), 7)

    def test_parentheses(self):
        self.assertEqual(evaluate("(1 + 2) * 3"), 9)
        self.assertEqual(evaluate("10 - (6 / 2)"), 7)

    def test_complex_expressions(self):
        self.assertEqual(evaluate("2 * (3 + 4) - 5"), 9)
        self.assertEqual(evaluate("(10 + 5) / (3 - 1)"), 7)

    def test_invalid_cases(self):
        with self.assertRaises(ValueError):
            evaluate("")
        with self.assertRaises(ValueError):
            evaluate("1 + + 2")
        with self.assertRaises(ValueError):
            evaluate("+ 1 + 2")
        with self.assertRaises(ValueError):
            evaluate("1 + 2)")
        with self.assertRaises(ValueError):
            evaluate("(1 + 2")
        with self.assertRaises(ValueError):
            evaluate("1 / 0")
        with self.assertRaises(ValueError):
            evaluate("1 / 3")
        with self.assertRaises(ValueError):
            evaluate("5 3")

class TestStepByStepEval(unittest.TestCase):
    def test_step_by_step_eval(self):
        steps = step_by_step_eval("2 + 3 * 4")
        self.assertEqual(len(steps), 2)
        self.assertEqual(steps[0], (2, "+", 12, 14))
        self.assertEqual(steps[1], (2, "+", 12, 14))

class TestCheckItem(unittest.TestCase):
    def test_valid_item(self):
        item = {
            "id": "math.g3.v1.u02.p001",
            "subject": "math",
            "stage": "primary",
            "grade": 3,
            "volume": 1,
            "unit": "u02",
            "knowledgePoints": ["math.g3.v1.u02.k001"],
            "itemType": "math.observe_choice",
            "difficulty": 1,
            "stem": {"text": "算一算：9 + 4 × 6 = ？"},
            "options": [{"text": "78"}, {"text": "19"}, {"text": "33"}],
            "answer": {"kind": "choice", "index": 2},
            "params": {"hint": "视视：有乘法，先看乘法。", "expression": "9 + 4 × 6"},
            "explanation": {"text": "先算乘法 4 × 6 = 24，再算 9 + 24 = 33。"},
            "source": {
                "origin": "original",
                "reference": "人教版三年级上册第 2 单元 混合运算（概括，不入库原文）",
                "generator": "program"
            },
            "authored_by": "ai",
            "version": 1,
            "status": "draft"
        }
        problems = check_item(item)
        self.assertEqual(problems, [])

    def test_invalid_knowledge_point(self):
        item = {
            "id": "math.g3.v1.u02.p001",
            "subject": "math",
            "stage": "primary",
            "grade": 3,
            "volume": 1,
            "unit": "u02",
            "knowledgePoints": ["math.g3.v1.u02.k005"],
            "itemType": "math.observe_choice",
            "difficulty": 1,
            "stem": {"text": "算一算：9 + 4 × 6 = ？"},
            "options": [{"text": "78"}, {"text": "19"}, {"text": "33"}],
            "answer": {"kind": "choice", "index": 2},
            "params": {"hint": "视视：有乘法，先看乘法。", "expression": "9 + 4 × 6"},
            "explanation": {"text": "先算乘法 4 × 6 = 24，再算 9 + 24 = 33。"},
            "source": {
                "origin": "original",
                "reference": "人教版三年级上册第 2 单元 混合运算（概括，不入库原文）",
                "generator": "program"
            },
            "authored_by": "ai",
            "version": 1,
            "status": "draft"
        }
        problems = check_item(item)
        self.assertIn("knowledgePoints 不在允许范围内", str(problems))

    def test_wrong_answer(self):
        item = {
            "id": "math.g3.v1.u02.p001",
            "subject": "math",
            "stage": "primary",
            "grade": 3,
            "volume": 1,
            "unit": "u02",
            "knowledgePoints": ["math.g3.v1.u02.k001"],
            "itemType": "math.observe_choice",
            "difficulty": 1,
            "stem": {"text": "算一算：9 + 4 × 6 = ？"},
            "options": [{"text": "78"}, {"text": "19"}, {"text": "33"}],
            "answer": {"kind": "choice", "index": 0},
            "params": {"hint": "视视：有乘法，先看乘法。", "expression": "9 + 4 × 6"},
            "explanation": {"text": "先算乘法 4 × 6 = 24，再算 9 + 24 = 33。"},
            "source": {
                "origin": "original",
                "reference": "人教版三年级上册第 2 单元 混合运算（概括，不入库原文）",
                "generator": "program"
            },
            "authored_by": "ai",
            "version": 1,
            "status": "draft"
        }
        problems = check_item(item)
        self.assertIn("答案与计算结果不符", str(problems))

    def test_duplicate_options(self):
        item = {
            "id": "math.g3.v1.u02.p001",
            "subject": "math",
            "stage": "primary",
            "grade": 3,
            "volume": 1,
            "unit": "u02",
            "knowledgePoints": ["math.g3.v1.u02.k001"],
            "itemType": "math.observe_choice",
            "difficulty": 1,
            "stem": {"text": "算一算：9 + 4 × 6 = ？"},
            "options": [{"text": "78"}, {"text": "19"}, {"text": "19"}],
            "answer": {"kind": "choice", "index": 2},
            "params": {"hint": "视视：有乘法，先看乘法。", "expression": "9 + 4 × 6"},
            "explanation": {"text": "先算乘法 4 × 6 = 24，再算 9 + 24 = 33。"},
            "source": {
                "origin": "original",
                "reference": "人教版三年级上册第 2 单元 混合运算（概括，不入库原文）",
                "generator": "program"
            },
            "authored_by": "ai",
            "version": 1,
            "status": "draft"
        }
        problems = check_item(item)
        self.assertIn("选项文字不能重复", str(problems))

    def test_boolean_answer_index(self):
        item = {
            "id": "math.g3.v1.u02.p001",
            "subject": "math",
            "stage": "primary",
            "grade": 3,
            "volume": 1,
            "unit": "u02",
            "knowledgePoints": ["math.g3.v1.u02.k001"],
            "itemType": "math.observe_choice",
            "difficulty": 1,
            "stem": {"text": "算一算：9 + 4 × 6 = ？"},
            "options": [{"text": "78"}, {"text": "19"}, {"text": "33"}],
            "answer": {"kind": "choice", "index": True},
            "params": {"hint": "视视：有乘法，先看乘法。", "expression": "9 + 4 × 6"},
            "explanation": {"text": "先算乘法 4 × 6 = 24，再算 9 + 24 = 33。"},
            "source": {
                "origin": "original",
                "reference": "人教版三年级上册第 2 单元 混合运算（概括，不入库原文）",
                "generator": "program"
            },
            "authored_by": "ai",
            "version": 1,
            "status": "draft"
        }
        problems = check_item(item)
        self.assertIn("answer.index 不能是布尔值", str(problems))

class TestJudge(unittest.TestCase):
    def test_valid_judge(self):
        item = {
            "id": "math.g3.v1.u02.p001",
            "subject": "math",
            "stage": "primary",
            "grade": 3,
            "volume": 1,
            "unit": "u02",
            "knowledgePoints": ["math.g3.v1.u02.k001"],
            "itemType": "math.observe_choice",
            "difficulty": 1,
            "stem": {"text": "算一算：9 + 4 × 6 = ？"},
            "options": [{"text": "78"}, {"text": "19"}, {"text": "33"}],
            "answer": {"kind": "choice", "index": 2},
            "params": {"hint": "视视：有乘法，先看乘法。", "expression": "9 + 4 × 6"},
            "explanation": {"text": "先算乘法 4 × 6 = 24，再算 9 + 24 = 33。"},
            "source": {
                "origin": "original",
                "reference": "人教版三年级上册第 2 单元 混合运算（概括，不入库原文）",
                "generator": "program"
            },
            "authored_by": "ai",
            "version": 1,
            "status": "draft"
        }
        self.assertTrue(judge(item, 2))
        self.assertFalse(judge(item, 0))
        self.assertFalse(judge(item, 1))

    def test_invalid_judge(self):
        item = {
            "id": "math.g3.v1.u02.p001",
            "subject": "math",
            "stage": "primary",
            "grade": 3,
            "volume": 1,
            "unit": "u02",
            "knowledgePoints": ["math.g3.v1.u02.k001"],
            "itemType": "math.observe_choice",
            "difficulty": 1,
            "stem": {"text": "算一算：9 + 4 × 6 = ？"},
            "options": [{"text": "78"}, {"text": "19"}, {"text": "33"}],
            "answer": {"kind": "choice", "index": 2},
            "params": {"hint": "视视：有乘法，先看乘法。", "expression": "9 + 4 × 6"},
            "explanation": {"text": "先算乘法 4 × 6 = 24，再算 9 + 24 = 33。"},
            "source": {
                "origin": "original",
                "reference": "人教版三年级上册第 2 单元 混合运算（概括，不入库原文）",
                "generator": "program"
            },
            "authored_by": "ai",
            "version": 1,
            "status": "draft"
        }
        self.assertFalse(judge(item, None))
        self.assertFalse(judge(item, -1))
        self.assertFalse(judge(item, 3))
        self.assertFalse(judge(item, "0"))
        self.assertFalse(judge(item, 0.5))

class TestIntegration(unittest.TestCase):
    def test_generate_and_check(self):
        # 生成200道题
        with tempfile.TemporaryDirectory() as tmpdir:
            output_file = os.path.join(tmpdir, "items.json")
            cmd = [
                sys.executable, 
                os.path.join(os.path.dirname(__file__), "gen_u02.py"),
                "--count", "200",
                "--seed", "1",
                "--out", output_file
            ]
            result = subprocess.run(cmd, capture_output=True, text=True, cwd=os.path.dirname(__file__))
            self.assertEqual(result.returncode, 0)

            # 检查生成的题目
            cmd = [sys.executable, os.path.join(os.path.dirname(__file__), "check_u02.py"), output_file]
            result = subprocess.run(cmd, capture_output=True, text=True, cwd=os.path.dirname(__file__))
            self.assertEqual(result.returncode, 0)

if __name__ == "__main__":
    unittest.main()
