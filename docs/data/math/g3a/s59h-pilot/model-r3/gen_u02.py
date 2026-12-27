import argparse
import json
import random
import sys
import os

# 全局常量
KNOWLEDGE_POINTS = [
    "math.g3.v1.u02.k001",
    "math.g3.v1.u02.k002", 
    "math.g3.v1.u02.k003",
    "math.g3.v1.u02.k010"
]

# 题目格式
ITEM_FORMAT = {
    "subject": "math",
    "stage": "primary",
    "grade": 3,
    "volume": 1,
    "unit": "u02",
    "itemType": "math.observe_choice",
    "difficulty": 1,
    "authored_by": "ai",
    "version": 1,
    "status": "draft"
}

# 题目生成器
def generate_item(kp, seed):
    random.seed(seed)
    if kp == KNOWLEDGE_POINTS[0]:
        return generate_k001()
    elif kp == KNOWLEDGE_POINTS[1]:
        return generate_k002()
    elif kp == KNOWLEDGE_POINTS[2]:
        return generate_k003()
    elif kp == KNOWLEDGE_POINTS[3]:
        return generate_k010()
    else:
        raise ValueError("Unknown knowledge point")

def generate_k001():
    # 只有加减或只有乘除，从左往右计算
    ops = ['+', '−', '×', '÷']
    # 选择运算符类型：加减 or 乘除
    op_type = random.choice(['add_sub', 'mul_div'])
    
    if op_type == 'add_sub':
        # 加减
        a = random.randint(1, 100)
        b = random.randint(1, 100 - a) if a + b <= 100 else random.randint(1, 100)
        c = random.randint(1, 100 - a - b) if a + b + c <= 100 else random.randint(1, 100)
        op1 = random.choice(['+', '−'])
        op2 = random.choice(['+', '−'])
        expr = f"{a} {op1} {b} {op2} {c}"
    else:
        # 乘除
        a = random.randint(2, 9)
        b = random.randint(2, 9)
        c = random.randint(1, 9) if a * b <= 100 and (a * b) % b == 0 else random.randint(1, 9)
        op1 = random.choice(['×', '÷'])
        op2 = random.choice(['×', '÷'])
        expr = f"{a} {op1} {b} {op2} {c}"
    
    # 计算结果
    result = evaluate(expr)
    
    # 生成选项
    options = [result]
    while len(options) < 3:
        wrong = result + random.choice([-10, -1, 1, 10])
        if wrong >= 0 and wrong not in options:
            options.append(wrong)
    random.shuffle(options)
    
    # 构造题目
    item = ITEM_FORMAT.copy()
    item["id"] = f"math.g3.v1.u02.p{len(items)+1:03d}"
    item["knowledgePoints"] = [KNOWLEDGE_POINTS[0]]
    item["stem"] = {"text": f"算一算：{expr} = ？"}
    item["options"] = [{"text": str(opt)} for opt in options]
    item["answer"] = {"kind": "choice", "index": options.index(result)}
    item["params"] = {"hint": "视视：注意运算顺序。", "expression": expr}
    item["explanation"] = {"text": f"先算 {expr} = {result}。"}
    
    return item

def generate_k002():
    # 既有乘除又有加减：先算乘除，再算加减
    a = random.randint(1, 100)
    b = random.randint(2, 9)
    c = random.randint(1, 100)
    d = random.randint(2, 9) if random.choice([True, False]) else None
    
    # 生成表达式
    if d is not None:
        # 四个数：a op1 b op2 c op3 d
        ops = ['+', '−', '×', '÷']
        op1 = random.choice(['+', '−'])
        op2 = random.choice(['+', '−', '×', '÷'])
        op3 = random.choice(['+', '−', '×', '÷'])
        expr = f"{a} {op1} {b} {op2} {c} {op3} {d}"
    else:
        # 三个数：a op1 b op2 c
        ops = ['+', '−', '×', '÷']
        op1 = random.choice(['+', '−'])
        op2 = random.choice(['+', '−', '×', '÷'])
        expr = f"{a} {op1} {b} {op2} {c}"
    
    # 计算结果
    result = evaluate(expr)
    
    # 生成选项
    options = [result]
    while len(options) < 3:
        wrong = result + random.choice([-10, -1, 1, 10])
        if wrong >= 0 and wrong not in options:
            options.append(wrong)
    random.shuffle(options)
    
    # 构造题目
    item = ITEM_FORMAT.copy()
    item["id"] = f"math.g3.v1.u02.p{len(items)+1:03d}"
    item["knowledgePoints"] = [KNOWLEDGE_POINTS[1]]
    item["stem"] = {"text": f"算一算：{expr} = ？"}
    item["options"] = [{"text": str(opt)} for opt in options]
    item["answer"] = {"kind": "choice", "index": options.index(result)}
    item["params"] = {"hint": "视视：有乘除，先看乘除。", "expression": expr}
    item["explanation"] = {"text": f"先算 {expr} = {result}。"}
    
    return item

def generate_k003():
    # 小括号：先算括号里面的
    a = random.randint(1, 100)
    b = random.randint(1, 100)
    c = random.randint(2, 9)
    d = random.randint(2, 9) if random.choice([True, False]) else None
    
    # 生成表达式
    if d is not None:
        # 四个数：(a op1 b) op2 c op3 d 或 a op1 (b op2 c) op3 d
        ops = ['+', '−']
        op1 = random.choice(ops)
        op2 = random.choice(['+', '−', '×', '÷'])
        op3 = random.choice(['+', '−', '×', '÷'])
        if random.choice([True, False]):
            expr = f"({a} {op1} {b}) {op2} {c} {op3} {d}"
        else:
            expr = f"{a} {op1} ({b} {op2} {c}) {op3} {d}"
    else:
        # 三个数：(a op1 b) op2 c 或 a op1 (b op2 c)
        ops = ['+', '−']
        op1 = random.choice(ops)
        op2 = random.choice(['+', '−', '×', '÷'])
        if random.choice([True, False]):
            expr = f"({a} {op1} {b}) {op2} {c}"
        else:
            expr = f"{a} {op1} ({b} {op2} {c})"
    
    # 计算结果
    result = evaluate(expr)
    
    # 生成选项
    options = [result]
    while len(options) < 3:
        wrong = result + random.choice([-10, -1, 1, 10])
        if wrong >= 0 and wrong not in options:
            options.append(wrong)
    random.shuffle(options)
    
    # 构造题目
    item = ITEM_FORMAT.copy()
    item["id"] = f"math.g3.v1.u02.p{len(items)+1:03d}"
    item["knowledgePoints"] = [KNOWLEDGE_POINTS[2]]
    item["stem"] = {"text": f"算一算：{expr} = ？"}
    item["options"] = [{"text": str(opt)} for opt in options]
    item["answer"] = {"kind": "choice", "index": options.index(result)}
    item["params"] = {"hint": "视视：注意括号优先。", "expression": expr}
    item["explanation"] = {"text": f"先算 {expr} = {result}。"}
    
    return item

def generate_k010():
    # 比大小
    a = random.randint(1, 100)
    b = random.randint(2, 9)
    c = random.randint(1, 100)
    
    # 左边表达式
    left_expr = f"{a} + {b} × {c}"
    left_result = evaluate(left_expr)
    
    # 右边表达式（带括号）
    right_expr = f"({a} + {b}) × {c}"
    right_result = evaluate(right_expr)
    
    # 确保左右结果不同
    if left_result == right_result:
        c = random.randint(1, 100)  # 改变 c
        right_expr = f"({a} + {b}) × {c}"
        right_result = evaluate(right_expr)
    
    # 判断符号
    if left_result > right_result:
        correct_symbol = ">"
    elif left_result < right_result:
        correct_symbol = "<"
    else:
        correct_symbol = "="

    # 生成选项
    options = [">", "<", "="]
    random.shuffle(options)
    
    # 构造题目
    item = ITEM_FORMAT.copy()
    item["id"] = f"math.g3.v1.u02.p{len(items)+1:03d}"
    item["knowledgePoints"] = [KNOWLEDGE_POINTS[3]]
    item["stem"] = {"text": f"在 ○ 里填 >、<、=：{left_expr} ○ {right_expr}"}
    item["options"] = [{"text": opt} for opt in options]
    item["answer"] = {"kind": "choice", "index": options.index(correct_symbol)}
    item["params"] = {"hint": "视视：先算出两边的结果。", "left": left_expr, "right": right_expr}
    item["explanation"] = {"text": f"{left_expr}：{left_result}；{right_expr}：{right_result}；{left_result} {correct_symbol} {right_result}。"}
    
    return item

def evaluate(expr):
    # 替换运算符
    expr = expr.replace('−', '-').replace('×', '*').replace('÷', '/')
    # 去除空格
    expr = expr.replace(' ', '')
    if not expr:
        raise ValueError("Empty expression")
    
    # 检查括号配对
    bracket_count = 0
    for char in expr:
        if char == '(':
            bracket_count += 1
        elif char == ')':
            bracket_count -= 1
            if bracket_count < 0:
                raise ValueError("Mismatched brackets")
    if bracket_count != 0:
        raise ValueError("Mismatched brackets")
    
    # 检查非法字符
    valid_chars = set('0123456789+-*/()')
    for char in expr:
        if char not in valid_chars:
            raise ValueError(f"Invalid character: {char}")
    
    # 使用递归下降解析器计算表达式
    def parse_expression(tokens, pos):
        result, pos = parse_term(tokens, pos)
        while pos < len(tokens) and tokens[pos] in ['+', '-']:
            op = tokens[pos]
            pos += 1
            right, pos = parse_term(tokens, pos)
            if op == '+':
                result += right
            else:
                result -= right
        return result, pos
    
    def parse_term(tokens, pos):
        result, pos = parse_factor(tokens, pos)
        while pos < len(tokens) and tokens[pos] in ['*', '/']:
            op = tokens[pos]
            pos += 1
            right, pos = parse_factor(tokens, pos)
            if op == '*':
                result *= right
            else:
                if right == 0:
                    raise ValueError("Division by zero")
                if result % right != 0:
                    raise ValueError("Division not integer")
                result //= right
        return result, pos
    
    def parse_factor(tokens, pos):
        if pos >= len(tokens):
            raise ValueError("Unexpected end of expression")
        
        token = tokens[pos]
        if token == '(':
            pos += 1
            result, pos = parse_expression(tokens, pos)
            if pos >= len(tokens) or tokens[pos] != ')':
                raise ValueError("Missing closing parenthesis")
            pos += 1
            return result, pos
        elif token.isdigit():
            pos += 1
            return int(token), pos
        else:
            raise ValueError(f"Unexpected token: {token}")
    
    # 分词
    tokens = []
    i = 0
    while i < len(expr):
        if expr[i].isdigit():
            num = ''
            while i < len(expr) and expr[i].isdigit():
                num += expr[i]
                i += 1
            tokens.append(num)
        else:
            tokens.append(expr[i])
            i += 1
    
    # 计算结果
    result, pos = parse_expression(tokens, 0)
    if pos != len(tokens):
        raise ValueError("Unexpected token")
    
    return result

# 主程序
def main():
    parser = argparse.ArgumentParser(description="Generate math problems for grade 3 unit 2")
    parser.add_argument("--count", type=int, default=30, help="Number of problems to generate")
    parser.add_argument("--seed", type=int, default=1, help="Random seed")
    parser.add_argument("--out", required=True, help="Output file path")
    parser.add_argument("--exclude", help="Existing items file to exclude")
    
    args = parser.parse_args()
    
    # 设置随机种子
    random.seed(args.seed)
    
    # 加载排除列表
    excluded_stems = set()
    if args.exclude and os.path.exists(args.exclude):
        with open(args.exclude, 'r') as f:
            data = json.load(f)
            for item in data.get('items', []):
                stem_text = item.get('stem', {}).get('text', '').strip()
                # 清理空格和减号
                cleaned = ''.join(stem_text.split()).replace('−', '-')
                excluded_stems.add(cleaned)
    
    global items
    items = []
    count = 0
    
    while count < args.count:
        kp_index = count % len(KNOWLEDGE_POINTS)
        kp = KNOWLEDGE_POINTS[kp_index]
        
        # 尝试生成题目
        max_attempts = 2000
        attempts = 0
        
        while attempts < max_attempts:
            try:
                item = generate_item(kp, args.seed + count)
                stem_text = item['stem']['text'].strip()
                cleaned = ''.join(stem_text.split()).replace('−', '-')
                
                if cleaned not in excluded_stems:
                    items.append(item)
                    count += 1
                    break
            except Exception as e:
                pass
            attempts += 1
        
        if attempts >= max_attempts:
            raise RuntimeError(f"Failed to generate unique problem after {max_attempts} attempts")
    
    # 构造输出数据
    output_data = {
        "_meta": {
            "format": "math.g3.v1.u02",
            "generator": "gen_u02.py",
            "seed": args.seed,
            "count": len(items),
            "authored_by": "ai"
        },
        "items": items
    }
    
    # 写入文件
    with open(args.out, 'w', encoding='utf-8') as f:
        json.dump(output_data, f, ensure_ascii=False, indent=2)

if __name__ == "__main__":
    main()
