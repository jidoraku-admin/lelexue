import re
import sys
import json
import subprocess
import os

def evaluate(expr: str) -> int:
    # 移除所有空格
    expr = expr.replace(" ", "")
    if not expr:
        raise ValueError("Empty expression")
    
    # 检查是否包含非法字符
    allowed_chars = set("0123456789+-−×*÷/()")  # 包含减号U+2212和ASCII减号
    if not all(c in allowed_chars for c in expr):
        raise ValueError("Invalid characters")
    
    # 检查括号是否配对
    bracket_count = 0
    for i, c in enumerate(expr):
        if c == '(':
            bracket_count += 1
        elif c == ')':
            bracket_count -= 1
            if bracket_count < 0:
                raise ValueError("Mismatched brackets")
    if bracket_count != 0:
        raise ValueError("Mismatched brackets")

    # 替换运算符为标准形式
    expr = expr.replace('−', '-')
    expr = expr.replace('*', '×')
    expr = expr.replace('/', '÷')

    # 检查开头和结尾是否是运算符
    if expr.startswith(('+', '-', '×', '÷')) or expr.endswith(('+', '-', '×', '÷')):
        raise ValueError("Expression starts or ends with operator")

    # 检查连续运算符
    if re.search(r'[+\-×÷]{2,}', expr):
        raise ValueError("Consecutive operators")

    # 定义优先级
    def precedence(op):
        if op in ('+', '-'):
            return 1
        if op in ('×', '÷'):
            return 2
        return -1

    # 中缀转后缀（调度场算法）
    def infix_to_postfix(expression):
        output = []
        operator_stack = []
        i = 0
        while i < len(expression):
            c = expression[i]
            if c.isdigit():
                num = ""
                while i < len(expression) and expression[i].isdigit():
                    num += expression[i]
                    i += 1
                output.append(int(num))
                continue
            elif c == '(':
                operator_stack.append(c)
            elif c == ')':
                while operator_stack and operator_stack[-1] != '(':
                    output.append(operator_stack.pop())
                if not operator_stack:
                    raise ValueError("Mismatched brackets")
                operator_stack.pop()  # 弹出 '('
            else:  # 运算符
                while (operator_stack and 
                       operator_stack[-1] != '(' and
                       precedence(operator_stack[-1]) >= precedence(c)):
                    output.append(operator_stack.pop())
                operator_stack.append(c)
            i += 1

        while operator_stack:
            if operator_stack[-1] in '()':
                raise ValueError("Mismatched brackets")
            output.append(operator_stack.pop())

        return output

    # 计算后缀表达式
    def evaluate_postfix(postfix):
        stack = []
        for token in postfix:
            if isinstance(token, int):
                stack.append(token)
            else:
                if len(stack) < 2:
                    raise ValueError("Invalid expression")
                b = stack.pop()
                a = stack.pop()
                if token == '+':
                    result = a + b
                elif token == '-':
                    result = a - b
                elif token == '×':
                    result = a * b
                elif token == '÷':
                    if b == 0:
                        raise ValueError("Division by zero")
                    if a % b != 0:
                        raise ValueError("Non-integer division")
                    result = a // b
                else:
                    raise ValueError("Unknown operator")
                stack.append(result)
        if len(stack) != 1:
            raise ValueError("Invalid expression")
        return stack[0]

    try:
        postfix = infix_to_postfix(expr)
        return evaluate_postfix(postfix)
    except Exception as e:
        raise ValueError(str(e))

def steps(expr: str):
    # 返回每一步的计算过程 [(a, op, b, result), ...]
    expr = expr.replace(" ", "").replace('−', '-')
    if not expr:
        raise ValueError("Empty expression")
    
    def precedence(op):
        if op in ('+', '-'):
            return 1
        if op in ('×', '÷'):
            return 2
        return -1

    def infix_to_postfix(expression):
        output = []
        operator_stack = []
        i = 0
        while i < len(expression):
            c = expression[i]
            if c.isdigit():
                num = ""
                while i < len(expression) and expression[i].isdigit():
                    num += expression[i]
                    i += 1
                output.append(int(num))
                continue
            elif c == '(':
                operator_stack.append(c)
            elif c == ')':
                while operator_stack and operator_stack[-1] != '(':
                    output.append(operator_stack.pop())
                if not operator_stack:
                    raise ValueError("Mismatched brackets")
                operator_stack.pop()
            else:  # 运算符
                while (operator_stack and 
                       operator_stack[-1] != '(' and
                       precedence(operator_stack[-1]) >= precedence(c)):
                    output.append(operator_stack.pop())
                operator_stack.append(c)
            i += 1

        while operator_stack:
            if operator_stack[-1] in '()':
                raise ValueError("Mismatched brackets")
            output.append(operator_stack.pop())

        return output

    def evaluate_postfix(postfix):
        stack = []
        step_list = []
        for token in postfix:
            if isinstance(token, int):
                stack.append(token)
            else:
                if len(stack) < 2:
                    raise ValueError("Invalid expression")
                b = stack.pop()
                a = stack.pop()
                if token == '+':
                    result = a + b
                elif token == '-':
                    result = a - b
                elif token == '×':
                    result = a * b
                elif token == '÷':
                    if b == 0:
                        raise ValueError("Division by zero")
                    if a % b != 0:
                        raise ValueError("Non-integer division")
                    result = a // b
                else:
                    raise ValueError("Unknown operator")
                stack.append(result)
                step_list.append((a, token, b, result))
        if len(stack) != 1:
            raise ValueError("Invalid expression")
        return stack[0], step_list

    try:
        postfix = infix_to_postfix(expr)
        _, step_list = evaluate_postfix(postfix)
        return step_list
    except Exception as e:
        raise ValueError(str(e))

def check_item(item: dict) -> list[str]:
    problems = []
    
    # 检查必需字段
    required_fields = ["id", "subject", "stage", "grade", "volume", "unit",
                       "knowledgePoints", "itemType", "difficulty", "stem",
                       "options", "answer", "params", "explanation", "source",
                       "authored_by", "version", "status"]
    for field in required_fields:
        if field not in item:
            problems.append(f"Missing field: {field}")
    
    # 检查 knowledgePoints
    if "knowledgePoints" not in item or not isinstance(item["knowledgePoints"], list):
        problems.append("knowledgePoints must be a list")
    elif len(item["knowledgePoints"]) != 1:
        problems.append("knowledgePoints must have exactly one element")
    else:
        kp = item["knowledgePoints"][0]
        valid_kps = ["math.g3.v1.u02.k001", "math.g3.v1.u02.k002", 
                     "math.g3.v1.u02.k003", "math.g3.v1.u02.k010"]
        if kp not in valid_kps:
            problems.append(f"Invalid knowledgePoint: {kp}")

    # 检查 itemType
    if item.get("itemType") != "math.observe_choice":
        problems.append("itemType must be math.observe_choice")

    # 检查 answer
    if "answer" not in item or not isinstance(item["answer"], dict):
        problems.append("answer must be a dict")
    else:
        ans = item["answer"]
        if "kind" not in ans or ans["kind"] != "choice":
            problems.append("answer.kind must be choice")
        if "index" not in ans:
            problems.append("answer.index is missing")
        elif not isinstance(ans["index"], int) or ans["index"] < 0 or ans["index"] > 2:
            problems.append("answer.index must be an integer between 0 and 2")

    # 检查 options
    if "options" not in item or not isinstance(item["options"], list):
        problems.append("options must be a list")
    elif len(item["options"]) != 3:
        problems.append("options must have exactly 3 elements")
    else:
        texts = [opt.get("text", "") for opt in item["options"]]
        if len(set(texts)) != 3:
            problems.append("options must have distinct text values")
        for text in texts:
            try:
                num = int(text)
                if num < 0:
                    problems.append("option values must be non-negative integers")
            except ValueError:
                if not (text == ">" or text == "<" or text == "="):
                    problems.append("option values must be valid integers or comparison symbols")

    # 检查 stem
    if "stem" not in item or not isinstance(item["stem"], dict) or "text" not in item["stem"]:
        problems.append("stem.text is missing")
    
    # 检查 params
    if "params" not in item:
        problems.append("params is missing")

    # 根据知识点类型检查题面和参数
    kp = item["knowledgePoints"][0]
    stem_text = item["stem"]["text"]
    params = item["params"]

    if kp in ["math.g3.v1.u02.k001", "math.g3.v1.u02.k002", "math.g3.v1.u02.k003"]:
        # 计算题
        if not stem_text.startswith("算一算："):
            problems.append("Compute question stem must start with '算一算：'")
        expr = stem_text[5:].strip().rstrip("?")
        if not expr.endswith("="):
            problems.append("Compute question stem must end with '='")
        expr = expr[:-1].strip()
        if "expression" not in params:
            problems.append("params.expression is missing for compute question")
        elif params["expression"] != expr:
            problems.append("params.expression does not match stem.text")

        try:
            correct_result = evaluate(expr)
        except Exception as e:
            problems.append(f"Cannot evaluate expression: {str(e)}")
            return problems

        # 检查答案是否正确
        answer_index = item["answer"]["index"]
        option_texts = [opt.get("text", "") for opt in item["options"]]
        correct_text = str(correct_result)
        if option_texts[answer_index] != correct_text:
            problems.append("Answer index does not match correct result")

        # 检查选项是否都为非负整数
        for i, text in enumerate(option_texts):
            try:
                num = int(text)
                if num < 0:
                    problems.append(f"Option {i} is negative")
            except ValueError:
                problems.append(f"Option {i} is not an integer")

        # 检查选项是否互不相同
        if len(set(option_texts)) != 3:
            problems.append("Options must be distinct")

        # 检查范围
        try:
            step_list = steps(expr)
            for a, op, b, result in step_list:
                if not (0 <= result <= 100):
                    problems.append(f"Step {a} {op} {b} = {result} is out of range [0, 100]")
                if op == '-' and a < b:
                    problems.append(f"Subtraction {a} - {b} results in negative number")
                if op == '×':
                    if not (2 <= a <= 9 and 2 <= b <= 9):
                        problems.append(f"Multiplication {a} × {b} has factors outside [2,9]")
                if op == '÷':
                    if not (2 <= b <= 9 and a % b == 0 and 1 <= a // b <= 9):
                        problems.append(f"Division {a} ÷ {b} is invalid or result out of range [1,9]")
        except Exception as e:
            problems.append(f"Error in checking ranges: {str(e)}")

        # 检查讲解
        exp_text = item["explanation"]["text"]
        step_pattern = r'(\d+)\s*([+\-×÷])\s*(\d+)\s*=\s*(\d+)'
        matches = re.findall(step_pattern, exp_text)
        for match in matches:
            a, op, b, result = int(match[0]), match[1], int(match[2]), int(match[3])
            try:
                computed = evaluate(f"{a} {op} {b}")
                if computed != result:
                    problems.append(f"Explanation step {a} {op} {b} = {result} is incorrect")
            except Exception:
                problems.append(f"Explanation step {a} {op} {b} = {result} cannot be evaluated")

    elif kp == "math.g3.v1.u02.k010":
        # 比大小题
        if not stem_text.startswith("在 ○ 里填 >、<、=："):
            problems.append("Compare question stem must start with '在 ○ 里填 >、<、=：'")
        left_right = stem_text[10:].strip()
        if " ○ " not in left_right:
            problems.append("Compare question stem must contain ' ○ '")
        left, right = left_right.split(" ○ ")
        left = left.strip()
        right = right.strip()

        if "left" not in params or "right" not in params:
            problems.append("params.left and params.right are missing for compare question")

        if params["left"] != left:
            problems.append("params.left does not match stem.text")
        if params["right"] != right:
            problems.append("params.right does not match stem.text")

        try:
            left_result = evaluate(left)
            right_result = evaluate(right)
        except Exception as e:
            problems.append(f"Cannot evaluate one of the expressions: {str(e)}")
            return problems

        # 检查答案
        answer_index = item["answer"]["index"]
        option_texts = [opt.get("text", "") for opt in item["options"]]
        correct_symbol = ""
        if left_result > right_result:
            correct_symbol = ">"
        elif left_result < right_result:
            correct_symbol = "<"
        else:
            correct_symbol = "="

        if option_texts[answer_index] != correct_symbol:
            problems.append("Answer index does not match correct comparison symbol")

        # 检查选项是否为 >、<、=
        if set(option_texts) != {"<", ">", "="}:
            problems.append("Compare question options must be exactly >, <, =")

        # 检查范围
        try:
            step_list_left = steps(left)
            for a, op, b, result in step_list_left:
                if not (0 <= result <= 100):
                    problems.append(f"Left side step {a} {op} {b} = {result} is out of range [0, 100]")
                if op == '-' and a < b:
                    problems.append(f"Left subtraction {a} - {b} results in negative number")
                if op == '×':
                    if not (2 <= a <= 9 and 2 <= b <= 9):
                        problems.append(f"Left multiplication {a} × {b} has factors outside [2,9]")
                if op == '÷':
                    if not (2 <= b <= 9 and a % b == 0 and 1 <= a // b <= 9):
                        problems.append(f"Left division {a} ÷ {b} is invalid or result out of range [1,9]")

            step_list_right = steps(right)
            for a, op, b, result in step_list_right:
                if not (0 <= result <= 100):
                    problems.append(f"Right side step {a} {op} {b} = {result} is out of range [0, 100]")
                if op == '-' and a < b:
                    problems.append(f"Right subtraction {a} - {b} results in negative number")
                if op == '×':
                    if not (2 <= a <= 9 and 2 <= b <= 9):
                        problems.append(f"Right multiplication {a} × {b} has factors outside [2,9]")
                if op == '÷':
                    if not (2 <= b <= 9 and a % b == 0 and 1 <= a // b <= 9):
                        problems.append(f"Right division {a} ÷ {b} is invalid or result out of range [1,9]")
        except Exception as e:
            problems.append(f"Error in checking ranges: {str(e)}")

        # 检查讲解
        exp_text = item["explanation"]["text"]
        step_pattern = r'(\d+)\s*([+\-×÷])\s*(\d+)\s*=\s*(\d+)'
        matches = re.findall(step_pattern, exp_text)
        for match in matches:
            a, op, b, result = int(match[0]), match[1], int(match[2]), int(match[3])
            try:
                computed = evaluate(f"{a} {op} {b}")
                if computed != result:
                    problems.append(f"Explanation step {a} {op} {b} = {result} is incorrect")
            except Exception:
                problems.append(f"Explanation step {a} {op} {b} = {result} cannot be evaluated")

    return problems

def judge(item: dict, chosen) -> bool:
    if not isinstance(chosen, int) or chosen < 0 or chosen > 2:
        return False
    answer_index = item["answer"]["index"]
    return chosen == answer_index

if __name__ == "__main__":
    if len(sys.argv) != 2:
        print("Usage: python check_u02.py items.json")
        sys.exit(1)

    filename = sys.argv[1]
    try:
        with open(filename, 'r', encoding='utf-8') as f:
            data = json.load(f)
    except Exception as e:
        print(f"Error reading file {filename}: {e}")
        sys.exit(1)

    if "items" not in data:
        print("File must contain an 'items' key")
        sys.exit(1)

    items = data["items"]
    total_count = len(items)
    error_count = 0

    for item in items:
        id_ = item.get("id", "unknown")
        problems = check_item(item)
        if problems:
            print(f"{id_}:")
            for p in problems:
                print(f"  {p}")
            error_count += 1

    print(f"共 {total_count} 题，有问题 {error_count} 题")

    if error_count > 0:
        sys.exit(1)
    else:
        sys.exit(0)
