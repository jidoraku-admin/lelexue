// MA-61 R2：算式拆解台判定与数据。
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_math/build/expr_judge.dart';

const _path = 'assets/pep/g3a/data/math-g3-unit02-expr-items.json';

String _one(Map<String, dynamic> over) {
  final base = <String, dynamic>{
    'id': 'x1',
    'itemType': 'math.build',
    'variant': 'expr_order',
    'knowledgePoint': 'math.g3.v1.u02.k002',
    'prompt': 'p',
    'tokens': ['8', '+', '2', '×', '3'],
    'order': [1, 0],
    'steps': [6, 14],
  };
  base.addAll(over);
  return jsonEncode({
    'items': [base],
  });
}

void main() {
  late List<ExprItem> items;
  ExprItem byTokens(String t, {bool parens = false}) => items.firstWhere(
    (i) => i.tokens.join() == t && (i.parens != null) == parens,
  );
  setUpAll(() {
    items = parseExprItems(File(_path).readAsStringSync());
  });

  test('数据：id 不重复，每题的 steps 与机械算出一致', () {
    expect(items.map((i) => i.id).toSet().length, items.length);
    for (final i in items) {
      expect(evaluateSteps(i, i.order), i.steps, reason: i.id);
    }
  });

  test('MA-192：不选括号的题，牌面只写原式里该运算符左右的数，不亮出次序', () {
    for (final it in items.where((i) => !i.askParens)) {
      for (var k = 0; k < it.opCount; k++) {
        final sym = it.operatorAt(k) == '-' ? '−' : it.operatorAt(k);
        expect(
          it.cardLabel(k),
          '${it.tokens[2 * k]} $sym ${it.tokens[2 * k + 2]}',
          reason: it.id,
        );
      }
    }
    // 8 + 2 × 3：「+」牌写 8 + 2，不再写 8 + 6（那样先乘的答案就写在牌上了）。
    expect(
      items.firstWhere((i) => i.id.endsWith('e001')).cardLabel(0),
      '8 + 2',
    );
    expect(
      items.firstWhere((i) => i.id.endsWith('e003')).cardLabel(1),
      '6 − 4',
    );
  });

  test('MA-192：牌堆摆放次序固定但不等于正确次序，也不是同级等价次序', () {
    for (final it in items) {
      final d = exprDisplayOrder(it);
      expect([...d]..sort(), [for (var k = 0; k < it.opCount; k++) k]);
      expect(exprDisplayOrder(it), d, reason: '同一题每次一样 ${it.id}');
      if (it.opCount >= 2) {
        expect(d, isNot(it.order), reason: it.id);
        if (it.opCount >= 3) {
          for (final e in it.equivalentOrders) {
            expect(d, isNot(e), reason: it.id);
          }
        }
      }
    }
  });

  test('MA-192：先放第 2 张牌时，第 1 步写的就是那张牌上的算式（不再把 14−4 当成 6−4）', () {
    final it = items.firstWhere((i) => i.id.endsWith('e003')); // 20 − 6 − 4
    final t = traceSteps(it, [1, 0])!;
    expect(it.cardLabel(1), '6 − 4');
    expect(t.first.text, '6 − 4 = 2');
  });

  test('运算牌：括号圈住的一段在牌上写成整体', () {
    final it = byTokens('8+2×3');
    expect(it.cardLabel(1), '2 × 3');
    expect(it.cardLabel(1, parens: const ParenSpan(0, 1)), '(8 + 2) × 3');
    expect(it.cardLabel(0, parens: const ParenSpan(0, 1)), '8 + 2');
  });

  test('8+2×3：先乘判对，先加判错且结果 30 与 14 不同', () {
    final it = byTokens('8+2×3');
    expect(judgeExpr(it, [1, 0], null).correct, isTrue);
    final wrong = judgeExpr(it, [0, 1], null);
    expect(wrong.correct, isFalse);
    expect(wrong.firstWrongStep, 0);
    expect(evaluateSteps(it, [0, 1]).last, 30);
    expect(evaluateSteps(it, [1, 0]).last, 14);
  });

  test('(8+2)×3：括号位置错判错，次序对也不行', () {
    final it = byTokens('8+2×3', parens: true);
    expect(judgeExpr(it, [0, 1], const ParenSpan(0, 1)).correct, isTrue);
    final r = judgeExpr(it, [0, 1], const ParenSpan(1, 2));
    expect(r.correct, isFalse);
    expect(r.parensCorrect, isFalse);
    expect(judgeExpr(it, [0, 1], null).correct, isFalse);
  });

  test('同级运算：从左往右与允许的等价次序都对，多余次序不对', () {
    final it = byTokens('4×3+5×2');
    expect(judgeExpr(it, [0, 2, 1], null).correct, isTrue);
    expect(judgeExpr(it, [2, 0, 1], null).correct, isTrue);
    // 只有加减且先后会改变结果的题：先算后面两个就不对（MA-192：不能靠蒙）。
    final minusPlus = byTokens('40-15+9');
    expect(judgeExpr(minusPlus, [0, 1], null).correct, isTrue);
    expect(judgeExpr(minusPlus, [1, 0], null).correct, isFalse);
    final three = byTokens('5+3×4-2');
    expect(judgeExpr(three, [1, 0, 2], null).correct, isTrue);
    expect(judgeExpr(three, [1, 2, 0], null).correct, isTrue);
    expect(judgeExpr(three, [0, 1, 2], null).correct, isFalse);
  });

  test('空盘、过少、重复、越界的次序判错', () {
    final it = byTokens('8+2×3');
    expect(judgeExpr(it, [], null).correct, isFalse);
    expect(judgeExpr(it, [1], null).correct, isFalse);
    expect(judgeExpr(it, [1, 1], null).correct, isFalse);
    expect(judgeExpr(it, [1, 5], null).correct, isFalse);
    expect(traceSteps(it, [1, 1]), isNull);
  });

  test('第一个对不上的步号：前面对、后面错', () {
    final three = byTokens('5+3×4-2');
    expect(judgeExpr(three, [1, 0, 2], null).firstWrongStep, isNull);
    expect(judgeExpr(three, [1, 2], null).firstWrongStep, 2);
  });

  test('解析：steps 与 evaluateSteps 不一致抛 FormatException', () {
    expect(
      () => parseExprItems(
        _one({
          'steps': [6, 15],
        }),
      ),
      throwsFormatException,
    );
    expect(parseExprItems(_one({})).length, 1);
  });

  test('解析：除不尽、负数中间结果的题不得出现', () {
    expect(
      () => parseExprItems(
        _one({
          'tokens': ['7', '÷', '2', '+', '1'],
          'order': [0, 1],
          'steps': [3, 4],
        }),
      ),
      throwsFormatException,
    );
    expect(
      () => parseExprItems(
        _one({
          'tokens': ['3', '-', '5', '+', '9'],
          'order': [0, 1],
          'steps': [-2, 7],
        }),
      ),
      throwsFormatException,
    );
  });

  test('解析：次序违反先乘后加、括号范围越界、id 重复、空题库、坏格式', () {
    expect(
      () => parseExprItems(
        _one({
          'order': [0, 1],
          'steps': [10, 30],
        }),
      ),
      throwsFormatException,
    );
    expect(
      () => parseExprItems(
        _one({
          'parens': {'start': 0, 'end': 5},
        }),
      ),
      throwsFormatException,
    );
    expect(
      () => parseExprItems(_one({'itemType': 'math.apply_choice'})),
      throwsFormatException,
    );
    expect(
      () => parseExprItems(_one({'knowledgePoint': 'bad'})),
      throwsFormatException,
    );
    expect(
      () => parseExprItems(
        _one({
          'tokens': ['8', '+', '2'],
        }),
      ),
      throwsFormatException,
    );
    expect(() => parseExprItems('{"items":[]}'), throwsFormatException);
    expect(() => parseExprItems('[]'), throwsFormatException);
    final dup = jsonDecode(_one({}))['items'][0];
    expect(
      () => parseExprItems(
        jsonEncode({
          'items': [dup, dup],
        }),
      ),
      throwsFormatException,
    );
  });

  test('括号题不让学生选括号时不合法', () {
    expect(
      () => parseExprItems(
        _one({
          'parens': {'start': 0, 'end': 1},
          'askParens': false,
          'order': [0, 1],
          'steps': [10, 30],
        }),
      ),
      throwsFormatException,
    );
  });
}
