#!/usr/bin/env python3

import sys
import json
import re
from typing import List, Dict, Any, Optional

# 用于解析和计算表达式
def evaluate(expr: str) -> int:
    """
    计算一个算式字符串。
    支持 + − - × * ÷ / 和小括号，空格可有可无。
    按「先括号、再乘除、后加减，同级从左往右」计算。
    出现下面任何情况都抛 ValueError：
        空串、非法字符、括号不配对、两个运算符相连、以运算符开头或结尾、除以0、除不尽（结果不是整数）。
    """
    if not expr:
        raise ValueError("空串")

    # 替换符号
    expr = expr.replace("−", "-")
    expr = expr.replace("×", "*")
    expr = expr.replace("÷", "/")

    # 去除空格
    expr = ''.join(expr.split())

    if not expr:
        raise ValueError("空串")

    # 检查是否以运算符开头或结尾
    if expr.startswith(("+", "-", "*", "/")) or expr.endswith(("+", "-", "*", "/")):
        raise ValueError("表达式不能以运算符开头或结尾")

    # 检查非法字符
    allowed_chars = set("0123456789+-*/()")
    if not all(c in allowed_chars for c in expr):
        raise ValueError("包含非法字符")

    # 检查括号配对
    paren_count = 0
    for i, c in enumerate(expr):
        if c == "(":
            paren_count += 1
        elif c == ")":
            paren_count -= 1
            if paren_count < 0:
                raise ValueError("括号不配对")
    if paren_count != 0:
        raise ValueError("括号不配对")

    # 检查两个运算符相连
    for i in range(len(expr) - 1):
        if expr[i] in "+-*/" and expr[i+1] in "+-*/":
            raise ValueError("两个运算符相连")

    # 检查数与数之间必须有运算符
    i = 0
    while i < len(expr):
        if expr[i].isdigit():
            j = i
            while j < len(expr) and expr[j].isdigit():
                j += 1
            if j < len(expr) and expr[j] not in "+-*/":
                raise ValueError("两个数之间必须有运算符")
            i = j
        else:
            i += 1

    # 使用递归下降解析器
    def parse_expression(tokens, pos):
        result, pos = parse_term(tokens, pos)
        while pos < len(tokens) and tokens[pos] in ["+", "-"]:
            op = tokens[pos]
            pos += 1
            right, pos = parse_term(tokens, pos)
            if op == "+":
                result += right
            else:
                result -= right
        return result, pos

    def parse_term(tokens, pos):
        result, pos = parse_factor(tokens, pos)
        while pos < len(tokens) and tokens[pos] in ["*", "/"]:
            op = tokens[pos]
            pos += 1
            right, pos = parse_factor(tokens, pos)
            if op == "*":
                result *= right
            else:
                if right == 0:
                    raise ValueError("除以0")
                if result % right != 0:
                    raise ValueError("除不尽")
                result //= right
        return result, pos

    def parse_factor(tokens, pos):
        if pos >= len(tokens):
            raise ValueError("表达式不完整")

        token = tokens[pos]
        if token == "(":
            pos += 1
            result, pos = parse_expression(tokens, pos)
            if pos >= len(tokens) or tokens[pos] != ")":
                raise ValueError("括号不配对")
            pos += 1
            return result, pos
        elif token.isdigit():
            pos += 1
            return int(token), pos
        else:
            raise ValueError(f"非法token: {token}")

    # 分词
    tokens = []
    i = 0
    while i < len(expr):
        if expr[i].isdigit():
            j = i
            while j < len(expr) and expr[j].isdigit():
                j += 1
            tokens.append(expr[i:j])
            i = j
        else:
            tokens.append(expr[i])
            i += 1

    # 计算
    result, pos = parse_expression(tokens, 0)
    if pos != len(tokens):
        raise ValueError("表达式不完整")

    return result

def step_by_step_eval(expr: str) -> List[Tuple[int, str, int, int]]:
    """
    按正确顺序逐步计算算式，返回每一步 (a, 运算符, b, 结果)
    """
    if not expr:
        raise ValueError("空串")

    # 替换符号
    expr = expr.replace("−", "-")
    expr = expr.replace("×", "*")
    expr = expr.replace("÷", "/")

    # 去除空格
    expr = ''.join(expr.split())

    if not expr:
        raise ValueError("空串")

    # 检查是否以运算符开头或结尾
    if expr.startswith(("+", "-", "*", "/")) or expr.endswith(("+", "-", "*", "/")):
        raise ValueError("表达式不能以运算符开头或结尾")

    # 检查非法字符
    allowed_chars = set("0123456789+-*/()")
    if not all(c in allowed_chars for c in expr):
        raise ValueError("包含非法字符")

    # 检查括号配对
    paren_count = 0
    for i, c in enumerate(expr):
        if c == "(":
            paren_count += 1
        elif c == ")":
            paren_count -= 1
            if paren_count < 0:
                raise ValueError("括号不配对")
    if paren_count != 0:
        raise ValueError("括号不配对")

    # 检查两个运算符相连
    for i in range(len(expr) - 1):
        if expr[i] in "+-*/" and expr[i+1] in "+-*/":
            raise ValueError("两个运算符相连")

    # 检查数与数之间必须有运算符
    i = 0
    while i < len(expr):
        if expr[i].isdigit():
            j = i
            while j < len(expr) and expr[j].isdigit():
                j += 1
            if j < len(expr) and expr[j] not in "+-*/":
                raise ValueError("两个数之间必须有运算符")
            i = j
        else:
            i += 1

    # 使用递归下降解析器
    def parse_expression(tokens, pos):
        result, pos = parse_term(tokens, pos)
        steps = []
        while pos < len(tokens) and tokens[pos] in ["+", "-"]:
            op = tokens[pos]
            pos += 1
            right, pos = parse_term(tokens, pos)
            steps.append((result, op, right, result + right if op == "+" else result - right))
            result = result + right if op == "+" else result - right
        return result, pos, steps

    def parse_term(tokens, pos):
        result, pos = parse_factor(tokens, pos)
        steps = []
        while pos < len(tokens) and tokens[pos] in ["*", "/"]:
            op = tokens[pos]
            pos += 1
            right, pos = parse_factor(tokens, pos)
            if op == "*":
                new_result = result * right
            else:
                if right == 0:
                    raise ValueError("除以0")
                if result % right != 0:
                    raise ValueError("除不尽")
                new_result = result // right
            steps.append((result, op, right, new_result))
            result = new_result
        return result, pos, steps

    def parse_factor(tokens, pos):
        if pos >= len(tokens):
            raise ValueError("表达式不完整")

        token = tokens[pos]
        if token == "(":
            pos += 1
            result, pos, inner_steps = parse_expression(tokens, pos)
            if pos >= len(tokens) or tokens[pos] != ")":
                raise ValueError("括号不配对")
            pos += 1
            return result, pos, inner_steps
        elif token.isdigit():
            pos += 1
            return int(token), pos, []
        else:
            raise ValueError(f"非法token: {token}")

    # 分词
    tokens = []
    i = 0
    while i < len(expr):
        if expr[i].isdigit():
            j = i
            while j < len(expr) and expr[j].isdigit():
                j += 1
            tokens.append(expr[i:j])
            i = j
        else:
            tokens.append(expr[i])
            i += 1

    # 计算
    result, pos, steps = parse_expression(tokens, 0)
    if pos != len(tokens):
        raise ValueError("表达式不完整")

    return steps

def is_valid_number(n: int) -> bool:
    return 1 <= n <= 100

def is_valid_multiplication(a: int, b: int) -> bool:
    return 2 <= a <= 9 and 2 <= b <= 9 and is_valid_number(a * b)

def is_valid_division(dividend: int, divisor: int) -> bool:
    return 2 <= divisor <= 9 and dividend % divisor == 0 and 1 <= dividend // divisor <= 9

def check_all_steps_valid(steps: List[Tuple[int, str, int, int]]) -> bool:
    """检查所有步骤是否满足范围要求"""
    for a, op, b, result in steps:
        # 检查数的范围
        if not (1 <= a <= 100 and 1 <= b <= 100):
            return False
        # 检查结果范围
        if not is_valid_number(result):
            return False
        # 检查乘法因数
        if op == "*":
            if not (2 <= a <= 9 and 2 <= b <= 9):
                return False
        # 检查除法
        elif op == "/":
            if not (2 <= b <= 9 and a % b == 0 and 1 <= a // b <= 9):
                return False
    return True

def check_item(item: Dict[str, Any]) -> List[str]:
    """
    检查一道题，返回发现的问题（中文短句），没问题返回空列表。
    """
    problems = []

    # 必需字段检查
    required_fields = ["id", "subject", "stage", "grade", "volume", "unit",
                       "knowledgePoints", "itemType", "difficulty", "stem",
                       "options", "answer", "params", "explanation", "source",
                       "authored_by", "version", "status"]
    for field in required_fields:
        try:
            if field not in item:
                problems.append(f"缺少字段: {field}")
        except Exception:
            problems.append(f"缺少字段: {field}")

    # knowledgePoints 检查
    try:
        kp_list = item.get("knowledgePoints", [])
        if not isinstance(kp_list, list) or len(kp_list) != 1:
            problems.append("knowledgePoints 必须是包含一个元素的列表")
        else:
            kp = kp_list[0]
            valid_kps = [
                "math.g3.v1.u02.k001",
                "math.g3.v1.u02.k002",
                "math.g3.v1.u02.k003",
                "math.g3.v1.u02.k010"
            ]
            if kp not in valid_kps:
                problems.append(f"knowledgePoints 不在允许范围内: {kp}")
    except Exception:
        problems.append("knowledgePoints 检查失败")

    # itemType 检查
    try:
        if item.get("itemType") != "math.observe_choice":
            problems.append("itemType 必须是 math.observe_choice")
    except Exception:
        problems.append("itemType 检查失败")

    # answer 检查
    try:
        answer = item.get("answer", {})
        if not isinstance(answer, dict) or answer.get("kind") != "choice":
            problems.append("answer 必须是 kind 为 choice 的字典")
        answer_index = answer.get("index")
        if not isinstance(answer_index, int) or answer_index < 0 or answer_index > 2:
            problems.append("answer.index 必须是 0~2 的整数")
        # 特别检查布尔值
        if isinstance(answer_index, bool):
            problems.append("answer.index 不能是布尔值")
    except Exception:
        problems.append("answer 检查失败")

    # options 检查
    try:
        options = item.get("options", [])
        if len(options) != 3:
            problems.append("options 必须有且仅有三个选项")
        option_texts = [opt.get("text", "") for opt in options]
        if len(set(option_texts)) != 3:
            problems.append("选项文字不能重复")
        for text in option_texts:
            try:
                num = int(text)
                if num < 0:
                    problems.append("选项必须是非负整数")
            except ValueError:
                if item["knowledgePoints"][0] == "math.g3.v1.u02.k010":
                    # 比大小题的选项可以是符号
                    if text not in [">", "<", "="]:
                        problems.append("比大小题选项必须是 >、< 或 =")
                else:
                    problems.append("计算题选项必须是整数")
    except Exception:
        problems.append("options 检查失败")

    # 题目内容检查
    try:
        stem_text = item["stem"].get("text", "")
        kp = item["knowledgePoints"][0]

        if kp in ["math.g3.v1.u02.k001", "math.g3.v1.u02.k002", "math.g3.v1.u02.k003"]:
            # 计算题
            match = re.search(r"算一算：(.+?) = ？", stem_text)
            if not match:
                problems.append("计算题题面格式错误")
            else:
                expr = match.group(1).strip()
                
                # 检查题面算式和 params.expression 是否一致
                try:
                    param_expr = item["params"].get("expression", "")
                    if expr != param_expr:
                        problems.append("题面算式与 params.expression 不一致")
                except Exception:
                    problems.append("params.expression 不存在或格式错误")

                try:
                    result = evaluate(expr)
                except Exception as e:
                    problems.append(f"表达式计算错误: {str(e)}")

                # 检查答案
                correct_index = item["answer"]["index"]
                correct_text = option_texts[correct_index]
                if correct_text != str(result):
                    problems.append("答案与计算结果不符")
                
                # 检查选项是否重复或为负数
                for i, text in enumerate(option_texts):
                    if i == correct_index:
                        continue
                    try:
                        num = int(text)
                        if num < 0:
                            problems.append("选项必须是非负整数")
                    except ValueError:
                        problems.append("计算题选项必须是整数")

        elif kp == "math.g3.v1.u02.k010":
            # 比大小题
            match = re.search(r"在 ○ 里填 >、<、=：(.+?) ○ (.+)", stem_text)
            if not match:
                problems.append("比大小题题面格式错误")
            else:
                left_expr = match.group(1).strip()
                right_expr = match.group(2).strip()

                # 检查题面算式和 params.left/right 是否一致
                try:
                    param_left = item["params"].get("left", "")
                    param_right = item["params"].get("right", "")
                    if left_expr != param_left or right_expr != param_right:
                        problems.append("题面算式与 params.left/right 不一致")
                except Exception:
                    problems.append("params.left 或 params.right 不存在或格式错误")

                try:
                    left_result = evaluate(left_expr)
                    right_result = evaluate(right_expr)
                except Exception as e:
                    problems.append(f"表达式计算错误: {str(e)}")

                # 检查符号
                correct_symbol = ""
                if left_result > right_result:
                    correct_symbol = ">"
                elif left_result < right_result:
                    correct_symbol = "<"
                else:
                    correct_symbol = "="

                correct_index = item["answer"]["index"]
                correct_text = option_texts[correct_index]
                if correct_text != correct_symbol:
                    problems.append("答案与计算结果不符")

                # 检查选项是否为符号
                for text in option_texts:
                    if text not in [">", "<", "="]:
                        problems.append("比大小题选项必须是 >、< 或 =")
    except Exception as e:
        problems.append(f"题目内容检查失败: {str(e)}")

    # 范围检查
    try:
        kp = item["knowledgePoints"][0]
        if kp in ["math.g3.v1.u02.k001", "math.g3.v1.u02.k002", "math.g3.v1.u02.k003"]:
            expr = item["params"].get("expression", "")
            try:
                steps = step_by_step_eval(expr)
                if not check_all_steps_valid(steps):
                    problems.append("计算过程中的某一步超出范围")
            except Exception as e:
                problems.append(f"范围检查失败: {str(e)}")
        elif kp == "math.g3.v1.u02.k010":
            left_expr = item["params"].get("left", "")
            right_expr = item["params"].get("right", "")
            try:
                left_steps = step_by_step_eval(left_expr)
                right_steps = step_by_step_eval(right_expr)
                if not check_all_steps_valid(left_steps) or not check_all_steps_valid(right_steps):
                    problems.append("计算过程中的某一步超出范围")
            except Exception as e:
                problems.append(f"范围检查失败: {str(e)}")
    except Exception as e:
        problems.append(f"范围检查失败: {str(e)}")

    # 讲解检查
    try:
        explanation_text = item["explanation"].get("text", "")
        kp = item["knowledgePoints"][0]
        
        if kp in ["math.g3.v1.u02.k001", "math.g3.v1.u02.k002", "math.g3.v1.u02.k003"]:
            # 检查讲解中的每一步计算是否正确
            steps = re.findall(r"(\d+.*?=\s*\d+)", explanation_text)
            for step in steps:
                try:
                    parts = step.split("=")
                    if len(parts) != 2:
                        problems.append(f"讲解格式错误: {step}")
                        continue
                    expr_part = parts[0].strip()
                    expected_result = int(parts[1].strip())
                    actual_result = evaluate(expr_part)
                    if actual_result != expected_result:
                        problems.append(f"讲解中计算错误: {step}")
                except Exception as e:
                    problems.append(f"讲解计算错误: {str(e)}")
        elif kp == "math.g3.v1.u02.k010":
            # 比大小题的讲解
            # 用正则匹配所有 a 运算符 b = c 形式的步骤
            steps = re.findall(r"(.+?) = (\d+), (.+?) = (\d+)", explanation_text)
            if not steps:
                problems.append("比大小题讲解格式错误")
            else:
                for i, step in enumerate(steps):
                    try:
                        left_expr = step[0]
                        left_result = int(step[1])
                        right_expr = step[2]
                        right_result = int(step[3])
                        actual_left = evaluate(left_expr)
                        actual_right = evaluate(right_expr)
                        if actual_left != left_result or actual_right != right_result:
                            problems.append(f"比大小题讲解计算错误: {step}")
                    except Exception as e:
                        problems.append(f"比大小题讲解计算错误: {str(e)}")
    except Exception as e:
        problems.append(f"讲解检查失败: {str(e)}")

    return problems

def judge(item: Dict[str, Any], chosen) -> bool:
    """
    学生选了第 chosen 个选项（从 0 起），对就返回 True。
    chosen 不是整数（含 None、字符串、小数、布尔值）或不在选项范围内时返回 False，不抛异常。
    """
    if not isinstance(chosen, int) or chosen < 0 or chosen > 2:
        return False

    answer = item.get("answer", {})
    correct_index = answer.get("index")
    if correct_index is None:
        return False

    return chosen == correct_index

def main():
    if len(sys.argv) != 2:
        print("Usage: python check_u02.py items.json")
        sys.exit(1)

    filename = sys.argv[1]
    try:
        with open(filename, "r", encoding="utf-8") as f:
            data = json.load(f)
    except Exception as e:
        print(f"读取文件失败: {e}")
        sys.exit(1)

    items = data.get("items", [])
    total_count = len(items)
    error_count = 0

    for i, item in enumerate(items):
        problems = check_item(item)
        if problems:
            print(f"{item['id']}:")
            for problem in problems:
                print(f"  - {problem}")
            error_count += 1

    print(f"共 {total_count} 题，有问题 {error_count} 题")

    if error_count > 0:
        sys.exit(1)
    else:
        sys.exit(0)

if __name__ == "__main__":
    main()
