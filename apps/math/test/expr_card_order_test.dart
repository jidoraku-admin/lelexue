// MA-192：运算牌摆放不得从左到右就是答案；错序反馈用学生实际放的牌。
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_math/build/expr_judge.dart';
import 'package:lelexue_math/build/expr_page.dart';

void main() {
  test('所有题的牌面摆放都不是任何一种正确次序，且是全排列', () {
    final dir = Directory('assets/pep');
    var checked = 0;
    for (final f in dir.listSync(recursive: true).whereType<File>()) {
      if (!f.path.endsWith('-expr-items.json')) continue;
      for (final item in parseExprItems(f.readAsStringSync())) {
        final d = exprCardDisplayOrder(item);
        // 两张牌且两种次序都对（如只有加减），任何摆法都是答案，无法避开。
        if (item.opCount == 2 && item.equivalentOrders.isNotEmpty) continue;
        expect([...d]..sort(), [for (var k = 0; k < item.opCount; k++) k]);
        for (final o in [item.order, ...item.equivalentOrders]) {
          expect(d, isNot(o), reason: '${item.id} 牌面次序等于答案');
        }
        checked++;
      }
    }
    expect(checked, greaterThan(0));
  });

  test('错序时第 1 步文案点明学生放的那张牌', () {
    final item = parseExprItems(
      '{"items":[{"id":"x","itemType":"math.build","variant":"expr_order",'
      '"knowledgePoint":"math.g3.v1.u02.k002","prompt":"p",'
      '"tokens":["6","+","8","-","4"],"order":[0,1],"steps":[14,10]}]}',
    ).single;
    final wrong = traceSteps(item, [1, 0])!;
    final text = exprTraceText(item, wrong.first, 0, null);
    expect(text, contains('8 − 4 = 4'));
    expect(text, isNot(contains('6 − 4')));
  });
}
