// 第3版后续：答错讲解只留两行、进度环答完即 +1、结算不重复小字、星的口径说明。
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_math/build/math_settlement.dart';
import 'package:lelexue_math/unit01/judge.dart';
import 'package:lelexue_math/unit01/unit01_page.dart';
import 'package:material_ui/material_ui.dart';

final _items = [
  for (var i = 1; i <= 3; i++)
    Unit01Item(
      id: 'math.g3.v1.u01.k00$i',
      game: 'other_game',
      prompt: '9 + 4 × 6 = ?',
      answer: '33',
      distractors: const ['78', '19'],
      hint: '视视：有乘法先看乘法。',
      explanation: '先乘后加。',
    ),
];

Future<void> _open(WidgetTester t, Size size) async {
  t.view.physicalSize = size;
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  await t.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: MathStepFlow(
          isLast: false,
          onNext: () {},
          child: Unit01Page(items: _items, showConcepts: false),
        ),
      ),
    ),
  );
  await t.pump();
}

void main() {
  for (final size in const [Size(360, 640), Size(1905, 840)]) {
    testWidgets('答错讲解只留「正确答案」与一行原因；进度环答完即 1/3 $size', (t) async {
      await _open(t, size);
      final wide = size.width >= 900;
      final sem = t.ensureSemantics();
      await t.pump();
      if (wide) expect(find.bySemanticsLabel(RegExp('已做 0 题')), findsWidgets);
      await t.tap(find.byKey(const Key('option-78')));
      await t.pump();
      expect(find.byKey(const Key('correct-answer')), findsOneWidget);
      expect(find.textContaining('正确做法'), findsNothing);
      expect(find.textContaining('解析：'), findsNothing);
      expect(find.textContaining('视视：有乘法先看乘法'), findsOneWidget); // 提示与解析并成一段，只出现一次
      expect(find.textContaining('先乘后加'), findsOneWidget);
      if (wide) expect(find.bySemanticsLabel(RegExp('已做 1 题')), findsWidgets);
      expect(find.textContaining('第 1 / 3 题'), findsWidgets);
      sem.dispose();
    });
  }
}
