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

def generate_k001() -> Dict:
    """生成只有加减或乘除的题目"""
    # 随机选择是加减还是乘除
    is_add_sub = random.choice([True, False])
    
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
            c = random.randint(2, 9)
            if is_valid_division(a * b, c):
                expr = f"{a} × {b} ÷ {c}"
                result = (a * b) // c
            else:
                # 如果不能整除，换一种方式
                c = random.choice([i for i in range(2, 10) if (a * b) % i == 0])
                expr = f"{a} × {b} ÷ {c}"
                result = (a * b) // c
        else:
            # 如果乘法不合法，换一种组合
            a = random.randint(2, 9)
            b = random.choice([i for i in range(2, 10) if is_valid_multiplication(a, i)])
            c = random.choice([i for i in range(2, 10) if (a * b) % i == 0])
            expr = f"{a} × {b} ÷ {c}"
            result = (a * b) // c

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
        "id": f"math.g3.v1.u02.p{len(items):03d}",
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

def generate_k002() -> Dict:
    """生成既有乘除又有加减的题目"""
    # 随机选择是先乘除还是先加减
    first_op = random.choice(["mul", "add"])
    
    if first_op == "mul":
        # 先乘除后加减
        a = random.randint(2, 9)
        b = random.randint(2, 9)
        c = random.randint(1, 100)
        d = random.randint(1, 100)
        
        if is_valid_multiplication(a, b):
            # 确保结果在范围内
            expr = f"{a} × {b} + {c}"
            result = a * b + c
            if not is_valid_number(result):
                return generate_k002()
            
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
            return generate_k002()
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
                return generate_k002()
            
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
            return generate_k002()

    stem_text = f"算一算：{expr} = ？"
    
    return {
        "id": f"math.g3.v1.u02.p{len(items):03d}",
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
        "explanation": {"text": f"先算乘法 {b} × {c} = {b * c}，再算 {a} + {b * c} = {result}。"},
        "source": {
            "origin": "original",
            "reference": "人教版三年级上册第 2 单元 混合运算（概括，不入库原文）",
            "generator": "program"
        },
        "authored_by": "ai",
        "version": 1,
        "status": "draft"
    }

def generate_k003() -> Dict:
    """生成带括号的题目"""
    # 随机选择括号位置
    pos = random.choice([1, 2])  # 1表示(a+b)*c，2表示a*(b+c)
    
    if pos == 1:
        a = random.randint(1, 100)
        b = random.randint(1, 100 - a)
        c = random.randint(2, 9)
        
        expr = f"({a} + {b}) × {c}"
        result = (a + b) * c
    else:
        a = random.randint(1, 100)
        b = random.randint(2, 9)
        c = random.randint(2, 9)
        
        expr = f"{a} × ({b} + {c})"
        result = a * (b + c)

    # 构造选项
    options = [result]
    while len(options) < 3:
        wrong = result + random.choice([-10, -1, 1, 10])
        if wrong not in options and wrong >= 0:
            options.append(wrong)
    random.shuffle(options)
    answer_index = options.index(result)

    stem_text = f"算一算：{expr} = ？"
    
    return {
        "id": f"math.g3.v1.u02.p{len(items):03d}",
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
        "explanation": {"text": f"先算括号里的 {a} + {b} = {a + b}，再算 ({a} + {b}) × {c} = {result}。"},
        "source": {
            "origin": "original",
            "reference": "人教版三年级上册第 2 单元 混合运算（概括，不入库原文）",
            "generator": "program"
        },
        "authored_by": "ai",
        "version": 1,
        "status": "draft"
    }

def generate_k010() -> Dict:
    """生成比大小题目"""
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
        return generate_k010()

    # 判断符号
    if result_left > result_right:
        correct_symbol = ">"
    elif result_left < result_right:
        correct_symbol = "<"
    else:
        correct_symbol = "="

    # 构造选项
    options = [">", "<", "="]
    random.shuffle(options)
    answer_index = options.index(correct_symbol)

    stem_text = f"在 ○ 里填 >、<、=：{left_expr} ○ {right_expr}"
    
    return {
        "id": f"math.g3.v1.u02.p{len(items):03d}",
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

def generate_item(kp: str) -> Dict:
    if kp == "math.g3.v1.u02.k001":
        return generate_k001()
    elif kp == "math.g3.v1.u02.k002":
        return generate_k002()
    elif kp == "math.g3.v1.u02.k003":
        return generate_k003()
    elif kp == "math.g3.v1.u02.k010":
        return generate_k010()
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
        item = generate_item(kp)
        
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
