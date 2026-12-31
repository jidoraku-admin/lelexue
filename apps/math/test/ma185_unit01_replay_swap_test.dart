// MA-185 ⑦：基础练习「再玩一组」换到下一组题，不是同一组重来。
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_math/build/math_settlement.dart';
import 'package:lelexue_math/unit01/judge.dart';
import 'package:lelexue_math/unit01/unit01_page.dart';
import 'package:material_ui/material_ui.dart';

final _items = [
  for (var i = 1; i <= 2; i++)
    Unit01Item(
      id: 'math.g3.v1.u01.k00$i',
      game: 'other_game',
      prompt: '第$i题',
      answer: '对',
      distractors: const ['错'],
      hint: '视视：第$i题的讲解。',
    ),
];

void main() {
  testWidgets('再玩一组换到下一道题，到头回到第一组', (t) async {
    t.view.physicalSize = const Size(800, 1200);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: MathStepFlow(
            isLast: false,
            onNext: () {},
            child: Unit01Page(items: _items, groupSize: 1, showConcepts: false),
          ),
        ),
      ),
    );
    Future<void> finish() async {
      await t.tap(find.byKey(const Key('option-对')));
      await t.pump();
      await t.tap(
        find.text('下一题').evaluate().isNotEmpty
            ? find.text('下一题')
            : find.text('我知道了'),
      );
      await t.pumpAndSettle();
    }

    expect(find.textContaining('第1题'), findsWidgets);
    await finish();
    await t.tap(find.byKey(const Key('math-replay')));
    await t.pumpAndSettle();
    expect(find.textContaining('第2题'), findsWidgets);
    expect(find.textContaining('第1题'), findsNothing);
    await finish();
    await t.tap(find.byKey(const Key('math-replay')));
    await t.pumpAndSettle();
    expect(find.textContaining('第1题'), findsWidgets);
  });
}
