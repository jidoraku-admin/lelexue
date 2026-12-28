// MA-192 批次 5：复验指出的「蒙得对」数据问题的回归检查。
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_math/build/expr_judge.dart';
import 'package:lelexue_math/build/fraction_judge.dart';

void main() {
  final expr = parseExprItems(
    File('assets/pep/g3a/data/math-g3-unit02-expr-items.json')
        .readAsStringSync(),
  );
  final frac = parseFractionItems(
    File('assets/pep/g3a/data/math-g3-unit06-build-items.json')
        .readAsStringSync(),
  );

  test('第 2 单元第 4 课：先后会改变结果，不靠蒙，且至少 2 道三张牌', () {
    for (final i in expr.where((i) => i.knowledgePointId.endsWith('.k007'))) {
      if (i.opCount == 2 &&
          i.parens == null &&
          i.tokens.every((t) => '×÷'.contains(t) == false)) {
        expect(i.equivalentOrders, isEmpty, reason: i.id);
      }
    }
    final l4 = expr.where((i) => i.knowledgePointId.endsWith('.k007')).toList();
    expect(l4.where((i) => i.opCount >= 3).length, greaterThanOrEqualTo(2));
  });

  test('第 2 单元第 7 课：前 5 题里至少 2 道三张牌', () {
    final l7 = expr
        .where(
          (i) => ['.k005', '.k006', '.k010'].any(i.knowledgePointId.endsWith),
        )
        .take(5)
        .toList();
    expect(l7.where((i) => i.opCount >= 3).length, greaterThanOrEqualTo(2));
  });

  test('第 6 单元第 2、3 课：不再全是「摆 a/b」或「满摆即过」', () {
    final l2 = frac.where((i) => i.knowledgePointId.endsWith('.k003')).toList();
    expect(
      l2
          .where(
            (i) =>
                i.prompt.contains('摆出') &&
                !RegExp(r'摆出 \d+/\d+').hasMatch(i.prompt),
          )
          .length,
      greaterThanOrEqualTo(3),
    );
    final l3 = frac.where((i) => i.knowledgePointId.endsWith('.k004')).toList();
    // 满摆（摆满整体）也算对的 greater 题最多 1 道。
    expect(
      l3.where((i) => i.mode == FractionMode.greater).length,
      lessThanOrEqualTo(1),
    );
  });
}
