// MA-183：应用挑战结算页有「下一步」说明、「这一局学到了什么」、「再玩一组」（换一组题）。
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_math/build/math_settlement.dart';
import 'package:lelexue_math/unit01/judge.dart';
import 'package:lelexue_math/unit01/unit01_page.dart';
import 'package:material_ui/material_ui.dart';

Unit01Item _item(int i) => Unit01Item(
  id: 'math.g3.v1.u01.k${100 + i}',
  game: 'match_viewpoint',
  prompt: '应用题 $i',
  answer: '对',
  distractors: const ['错'],
  hint: '讲解 $i：从不同位置看，看到的形状不同。',
);

Future<void> _pump(WidgetTester t, Size size, int n) async {
  t.view.physicalSize = size;
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  await t.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: MathStepFlow(
          onNext: () {},
          isLast: true,
          child: Unit01Page(
            items: const [],
            applyItems: [for (var i = 0; i < n; i++) _item(i)],
            startInApply: true,
            showConcepts: false,
          ),
        ),
      ),
    ),
  );
}

Future<void> _answer(WidgetTester t, int n) async {
  for (var i = 0; i < n; i++) {
    await t.tap(find.byKey(const Key('option-对')));
    await t.pump();
    await t.tap(find.text('下一题'));
    await t.pump();
  }
}

void main() {
  for (final size in const [Size(390, 844), Size(360, 640)]) {
    testWidgets('应用挑战结算页三项都在 ${size.width.toInt()}x${size.height.toInt()}', (
      t,
    ) async {
      await _pump(t, size, 3);
      await _answer(t, 3);
      expect(find.byKey(const Key('apply-next-hint')), findsOneWidget);
      expect(find.text('完成，回到课'), findsOneWidget);
      expect(find.byKey(const Key('math-replay')), findsOneWidget);
      expect(find.textContaining('学到了什么'), findsWidgets);
    });
  }

  testWidgets('再玩一组换了起点，首题不同', (t) async {
    await _pump(t, const Size(390, 844), 4);
    await _answer(t, 4);
    await t.tap(find.byKey(const Key('math-replay')));
    await t.pump();
    expect(find.textContaining('应用题 2'), findsOneWidget);
  });

  testWidgets('golden：应用挑战结算页（下一步、学到了什么、再玩一组）', (t) async {
    await _pump(t, const Size(390, 844), 3);
    await _answer(t, 3);
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/ma183_apply_settlement.png'),
    );
  });
}
