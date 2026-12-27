#!/usr/bin/env python3

import argparse
import json
import random
import sys
import os

from typing import List, Dict, Set, Tuple, Optional
from collections import defaultdict

# 常量定义
KNOWLEDGE_POINTS = [
    "math.g3.v1.u02.k001",
    "math.g3.v1.u02.k002",
    "math.g3.v1.u02.k003",
    "math.g3.v1.u02.k010"
]

# 生成器元数据
META = {
    "format": "math.g3.v1.u02",
    "generator": "gen_u02.py",
    "seed": 0,
    "count": 0,
    "authored_by": "ai"
}

def normalize_stem_text(text: str) -> str:
    """将题面文本标准化，用于比较"""
    return text.replace("−", "-").replace(" ", "")

def is_valid_number(n: int) -> bool:
    return 1 <= n <= 100

def is_valid_multiplication(a: int, b: int) -> bool:
    return 2 <= a <= 9 and 2 <= b <= 9 and is_valid_number(a * b)

def is_valid_division(dividend: int, divisor: int) -> bool:
    return 2 <= divisor <= 9 and dividend % divisor == 0 and 1 <= dividend // divisor <= 9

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
    # 遍历字符串，确保相邻的数字之间有运算符
    i = 0
    while i < len(expr):
        if expr[i].isdigit():
            j = i
            while j < len(expr) and expr[j].isdigit():
                j += 1
            # 检查下一个字符是否是运算符或结束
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

def generate_k001(item_id: int) -> Dict:
    """生成只有加减或乘除的题目"""
    # 随机选择是加减还是乘除
    is_add_sub = random.choice([True, False])
    
    max_attempts = 100
    attempts = 0
    
    while attempts < max_attempts:
        if is_add_sub:
            # 加减
            a = random.randint(1, 100)
            b = random.randint(1, 100 - a)  # 确保结果非负
            c = random.randint(1, 100 - (a + b) if a + b <= 100 else 100 - a)
            op1 = "+"
            op2 = "+"
            expr = f"{a} + {b} + {c}"
            result = a + b + c
        else:
            # 乘除
            a = random.randint(2, 9)
            b = random.randint(2, 9)
            if is_valid_multiplication(a, b):
                # 随机选择是 a*b/c 还是 a/b*c
                if random.choice([True, False]):
                    c = random.randint(2, 9)
                    if is_valid_division(a * b, c):
                        expr = f"{a} × {b} ÷ {c}"
                        result = (a * b) // c
                    else:
                        attempts += 1
                        continue
                else:
                    # a/b*c
                    c = random.randint(2, 9)
                    if is_valid_division(a, c):
                        expr = f"{a} ÷ {c} × {b}"
                        result = (a // c) * b
                    else:
                        attempts += 1
                        continue
            else:
                # 如果乘法不合法，换一种组合
                a = random.randint(2, 9)
                b = random.choice([i for i in range(2, 10) if is_valid_multiplication(a, i)])
                c = random.choice([i for i in range(2, 10) if (a * b) % i == 0])
                expr = f"{a} × {b} ÷ {c}"
                result = (a * b) // c

        # 检查每一步是否满足范围要求
        try:
            steps = step_by_step_eval(expr)
            if check_all_steps_valid(steps):
                break
        except Exception:
            pass
        
        attempts += 1
    
    if attempts >= max_attempts:
        raise RuntimeError("无法生成有效的 k001 题目")
    
    # 构造题目
    stem_text = f"算一算：{expr} = ？"
    options = [result]
    while len(options) < 3:
        wrong = result + random.choice([-10, -1, 1, 10])
        if wrong not in options and wrong >= 0:
            options.append(wrong)
    random.shuffle(options)
    answer_index = options.index(result)

    return {
        "id": f"math.g3.v1.u02.p{item_id:03d}",
        "subject": "math",
        "stage": "primary",
        "grade": 3,
        "volume": 1,
        "unit": "u02",
        "knowledgePoints": ["math.g3.v1.u02.k001"],
        "itemType": "math.observe_choice",
        "difficulty": 1,
        "stem": {"text": stem_text},
        "options": [{"text": str(opt)} for opt in options],
        "answer": {"kind": "choice", "index": answer_index},
        "params": {"hint": "视视：只有加减或乘除，从左往右算。", "expression": expr},
        "explanation": {"text": f"{expr} = {result}"},
        "source": {
            "origin": "original",
            "reference": "人教版三年级上册第 2 单元 混合运算（概括，不入库原文）",
            "generator": "program"
        },
        "authored_by": "ai",
        "version": 1,
        "status": "draft"
    }

def generate_k002(item_id: int) -> Dict:
    """生成既有乘除又有加减的题目"""
    max_attempts = 100
    attempts = 0
    
    while attempts < max_attempts:
        # 随机选择是先乘除还是先加减
        first_op = random.choice(["mul", "add"])
        
        if first_op == "mul":
            # 先乘除后加减
            a = random.randint(2, 9)
            b = random.randint(2, 9)
            c = random.randint(1, 100)
            d = random.randint(1, 100 - c) if c <= 100 else 0
            
            if is_valid_multiplication(a, b):
                # 确保结果在范围内
                expr = f"{a} × {b} + {c}"
                result = a * b + c
                if not is_valid_number(result):
                    attempts += 1
                    continue
                
                # 构造选项
                options = [result]
                while len(options) < 3:
                    wrong = result + random.choice([-10, -1, 1, 10])
                    if wrong not in options and wrong >= 0:
                        options.append(wrong)
                random.shuffle(options)
                answer_index = options.index(result)
            else:
                # 如果乘法不合法，重新生成
                attempts += 1
                continue
        else:
            # 先加减后乘除
            a = random.randint(1, 100)
            b = random.randint(1, 100 - a)
            c = random.randint(2, 9)
            d = random.randint(2, 9)
            
            if is_valid_multiplication(c, d):
                expr = f"{a} + {b} × {c}"
                result = a + b * c
                if not is_valid_number(result):
                    attempts += 1
                    continue
                
                # 构造选项
                options = [result]
                while len(options) < 3:
                    wrong = result + random.choice([-10, -1, 1, 10])
                    if wrong not in options and wrong >= 0:
                        options.append(wrong)
                random.shuffle(options)
                answer_index = options.index(result)
            else:
                # 如果乘法不合法，重新生成
                attempts += 1
                continue

        # 检查每一步是否满足范围要求
        try:
            steps = step_by_step_eval(expr)
            if check_all_steps_valid(steps):
                break
        except Exception:
            pass
        
        attempts += 1
    
    if attempts >= max_attempts:
        raise RuntimeError("无法生成有效的 k002 题目")

    stem_text = f"算一算：{expr} = ？"
    
    # 构造讲解
    explanation_steps = step_by_step_eval(expr)
    explanation_text = ""
    for i, (a, op, b, res) in enumerate(explanation_steps):
        if i == len(explanation_steps) - 1:
            explanation_text += f"{a} {op} {b} = {res}"
        else:
            explanation_text += f"{a} {op} {b} = {res}，"
    
    return {
        "id": f"math.g3.v1.u02.p{item_id:03d}",
        "subject": "math",
        "stage": "primary",
        "grade": 3,
        "volume": 1,
        "unit": "u02",
        "knowledgePoints": ["math.g3.v1.u02.k002"],
        "itemType": "math.observe_choice",
        "difficulty": 1,
        "stem": {"text": stem_text},
        "options": [{"text": str(opt)} for opt in options],
        "answer": {"kind": "choice", "index": answer_index},
        "params": {"hint": "视视：有乘法，先看乘法。", "expression": expr},
        "explanation": {"text": explanation_text},
        "source": {
            "origin": "original",
            "reference": "人教版三年级上册第 2 单元 混合运算（概括，不入库原文）",
            "generator": "program"
        },
        "authored_by": "ai",
        "version": 1,
        "status": "draft"
    }

def generate_k003(item_id: int) -> Dict:
    """生成带括号的题目"""
    max_attempts = 100
    attempts = 0
    
    while attempts < max_attempts:
        # 随机选择括号位置
        pos = random.choice([1, 2])  # 1表示(a+b)*c，2表示a*(b+c)
        
        if pos == 1:
            a = random.randint(1, 100)
            b = random.randint(1, 100 - a)
            c = random.randint(2, 9)
            
            # 确保括号内结果在范围内
            if a + b > 100:
                attempts += 1
                continue
                
            expr = f"({a} + {b}) × {c}"
            result = (a + b) * c
        else:
            a = random.randint(1, 100)
            b = random.randint(2, 9)
            c = random.randint(2, 9)
            
            # 确保括号内结果在范围内
            if b + c > 100:
                attempts += 1
                continue
                
            expr = f"{a} × ({b} + {c})"
            result = a * (b + c)

        # 检查每一步是否满足范围要求
        try:
            steps = step_by_step_eval(expr)
            if check_all_steps_valid(steps):
                break
        except Exception:
            pass
        
        attempts += 1
    
    if attempts >= max_attempts:
        raise RuntimeError("无法生成有效的 k003 题目")

    # 构造选项
    options = [result]
    while len(options) < 3:
        wrong = result + random.choice([-10, -1, 1, 10])
        if wrong not in options and wrong >= 0:
            options.append(wrong)
    random.shuffle(options)
    answer_index = options.index(result)

    stem_text = f"算一算：{expr} = ？"
    
    # 构造讲解
    explanation_steps = step_by_step_eval(expr)
    explanation_text = ""
    for i, (a, op, b, res) in enumerate(explanation_steps):
        if i == len(explanation_steps) - 1:
            explanation_text += f"{a} {op} {b} = {res}"
        else:
            explanation_text += f"{a} {op} {b} = {res}，"
    
    return {
        "id": f"math.g3.v1.u02.p{item_id:03d}",
        "subject": "math",
        "stage": "primary",
        "grade": 3,
        "volume": 1,
        "unit": "u02",
        "knowledgePoints": ["math.g3.v1.u02.k003"],
        "itemType": "math.observe_choice",
        "difficulty": 1,
        "stem": {"text": stem_text},
        "options": [{"text": str(opt)} for opt in options],
        "answer": {"kind": "choice", "index": answer_index},
        "params": {"hint": "视视：先算括号里的。", "expression": expr},
        "explanation": {"text": explanation_text},
        "source": {
            "origin": "original",
            "reference": "人教版三年级上册第 2 单元 混合运算（概括，不入库原文）",
            "generator": "program"
        },
        "authored_by": "ai",
        "version": 1,
        "status": "draft"
    }

def generate_k010(item_id: int) -> Dict:
    """生成比大小题目"""
    max_attempts = 100
    attempts = 0
    
    while attempts < max_attempts:
        # 随机选择是否使用括号
        use_paren = random.choice([True, False])
        
        if not use_paren:
            # 不使用括号
            a = random.randint(1, 100)
            b = random.randint(2, 9)
            c = random.randint(2, 9)
            
            left_expr = f"{a} + {b} × {c}"
            right_expr = f"{a} + {b} × {c}"
            result_left = a + b * c
            result_right = a + b * c
            
            # 确保结果不同
            if random.choice([True, False]):
                c += 1
                right_expr = f"{a} + {b} × {c}"
                result_right = a + b * c
        else:
            # 使用括号
            a = random.randint(1, 100)
            b = random.randint(2, 9)
            c = random.randint(2, 9)
            
            left_expr = f"{a} + {b} × {c}"
            right_expr = f"({a} + {b}) × {c}"
            result_left = a + b * c
            result_right = (a + b) * c

        # 确保结果不同
        if result_left == result_right:
            attempts += 1
            continue

        # 判断符号
        if result_left > result_right:
            correct_symbol = ">"
        elif result_left < result_right:
            correct_symbol = "<"
        else:
            correct_symbol = "="

        # 检查每一步是否满足范围要求
        try:
            left_steps = step_by_step_eval(left_expr)
            right_steps = step_by_step_eval(right_expr)
            if check_all_steps_valid(left_steps) and check_all_steps_valid(right_steps):
                break
        except Exception:
            pass
        
        attempts += 1
    
    if attempts >= max_attempts:
        raise RuntimeError("无法生成有效的 k010 题目")

    # 构造选项
    options = [">", "<", "="]
    random.shuffle(options)
    answer_index = options.index(correct_symbol)

    stem_text = f"在 ○ 里填 >、<、=：{left_expr} ○ {right_expr}"
    
    return {
        "id": f"math.g3.v1.u02.p{item_id:03d}",
        "subject": "math",
        "stage": "primary",
        "grade": 3,
        "volume": 1,
        "unit": "u02",
        "knowledgePoints": ["math.g3.v1.u02.k010"],
        "itemType": "math.observe_choice",
        "difficulty": 1,
        "stem": {"text": stem_text},
        "options": [{"text": opt} for opt in options],
        "answer": {"kind": "choice", "index": answer_index},
        "params": {"hint": "视视：先算出两边的结果。", "left": left_expr, "right": right_expr},
        "explanation": {"text": f"{left_expr} = {result_left}，{right_expr} = {result_right}，{result_left} {correct_symbol} {result_right}。"},
        "source": {
            "origin": "original",
            "reference": "人教版三年级上册第 2 单元 混合运算（概括，不入库原文）",
            "generator": "program"
        },
        "authored_by": "ai",
        "version": 1,
        "status": "draft"
    }

def generate_item(kp: str, item_id: int) -> Dict:
    if kp == "math.g3.v1.u02.k001":
        return generate_k001(item_id)
    elif kp == "math.g3.v1.u02.k002":
        return generate_k002(item_id)
    elif kp == "math.g3.v1.u02.k003":
        return generate_k003(item_id)
    elif kp == "math.g3.v1.u02.k010":
        return generate_k010(item_id)
    else:
        raise ValueError(f"Unknown knowledge point: {kp}")

def main():
    parser = argparse.ArgumentParser(description="生成混合运算题目")
    parser.add_argument("--count", type=int, default=30, help="题目数量，默认30")
    parser.add_argument("--seed", type=int, default=1, help="随机种子，默认1")
    parser.add_argument("--out", required=True, help="输出文件路径")
    parser.add_argument("--exclude", help="排除已有题目的文件路径")

    args = parser.parse_args()

    random.seed(args.seed)
    META["seed"] = args.seed
    META["count"] = args.count

    # 加载已有的题目
    existing_stems: Set[str] = set()
    if args.exclude and os.path.exists(args.exclude):
        with open(args.exclude, "r", encoding="utf-8") as f:
            data = json.load(f)
            for item in data.get("items", []):
                existing_stems.add(normalize_stem_text(item["stem"]["text"]))

    items: List[Dict] = []
    kp_index = 0
    attempts = 0
    max_attempts = args.count * 10  # 防止死循环

    while len(items) < args.count and attempts < max_attempts:
        kp = KNOWLEDGE_POINTS[kp_index % len(KNOWLEDGE_POINTS)]
        item = generate_item(kp, len(items))
        
        # 检查是否重复
        stem_text = normalize_stem_text(item["stem"]["text"])
        if stem_text in existing_stems:
            attempts += 1
            continue

        items.append(item)
        existing_stems.add(stem_text)
        kp_index += 1
        attempts += 1

    if len(items) < args.count:
        raise RuntimeError("无法生成足够的不重复题目")

    output = {
        "_meta": META,
        "items": items[:args.count]
    }

    with open(args.out, "w", encoding="utf-8") as f:
        json.dump(output, f, ensure_ascii=False, indent=2)

if __name__ == "__main__":
    main()
