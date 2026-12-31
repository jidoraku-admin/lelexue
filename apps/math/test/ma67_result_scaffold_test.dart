// MA-67：练习终点页使用共通 ResultScaffold（吉祥物、星级、奖励、再来一次）；390 与 1280 宽均可见。
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_math/build/math_settlement.dart';
import 'package:lelexue_math/unit01/judge.dart';
import 'package:lelexue_math/unit01/unit01_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart'
    show LxStars, Mascot, SettlementPanel;

final _items = [
  for (var i = 1; i <= 2; i++)
    Unit01Item(
      id: 'math.g3.v1.u01.k00$i',
      game: 'other_game',
      prompt: '第$i题',
      answer: '对',
      distractors: const ['错'],
    ),
];

void main() {
  for (final w in [390.0, 1280.0]) {
    testWidgets('终点页用结算样式并可再来一次（宽 ${w.toInt()}）', (tester) async {
      tester.view.physicalSize = Size(w, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(body: Unit01Page(items: _items, showConcepts: false)),
        ),
      );
      for (var i = 0; i < 2; i++) {
        await tester.tap(find.byKey(const Key('option-对')));
        await tester.pump();
        await tester.tap(find.text('下一题'));
        await tester.pump();
      }
      expect(find.byType(SettlementPanel), findsOneWidget);
      expect(find.byType(LxStars), findsOneWidget);
      expect(find.byKey(const Key('math-replay')), findsOneWidget);
      expect(find.byKey(const Key('summary')), findsOneWidget);
      await tester.tap(find.byKey(const Key('math-replay')));
      await tester.pump();
      expect(find.text('第1题'), findsOneWidget);
    });
  }

  Future<void> playToEnd(
    WidgetTester tester,
    Widget body, [
    double w = 390,
  ]) async {
    tester.view.physicalSize = Size(w, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(home: Scaffold(body: body)));
    for (var i = 0; i < 2; i++) {
      await tester.tap(find.byKey(const Key('option-对')));
      await tester.pump();
      await tester.tap(find.text('下一题'));
      await tester.pump();
    }
  }

  testWidgets('MA-106 有课流转：能看到乐乐、星级、下一步，点下一步走到下一个练习', (tester) async {
    var next = 0;
    await playToEnd(
      tester,
      MathStepFlow(
        onNext: () => next++,
        isLast: false,
        child: Unit01Page(items: _items, showConcepts: false),
      ),
    );
    expect(find.byType(Mascot), findsWidgets);
    expect(find.byType(LxStars), findsOneWidget);
    expect(find.text('下一步'), findsOneWidget);
    await expectLater(
      find.byType(SettlementPanel),
      matchesGoldenFile('goldens/ma106_unit01_settlement.png'),
    );
    await tester.tap(find.text('下一步'));
    await tester.pump();
    expect(next, 1);
  });

  testWidgets('MA-106 最后一个练习：下一步改为「完成，回到课」', (tester) async {
    await playToEnd(
      tester,
      MathStepFlow(
        onNext: () {},
        isLast: true,
        child: Unit01Page(items: _items, showConcepts: false),
      ),
    );
    expect(find.text('完成，回到课'), findsOneWidget);
    expect(find.byType(Mascot), findsWidgets);
    expect(find.byType(LxStars), findsOneWidget);
  });

  testWidgets('MA-106 无课流转（flow == null）：仍有乐乐、星级，可再玩一组', (tester) async {
    await playToEnd(tester, Unit01Page(items: _items, showConcepts: false));
    expect(find.byType(Mascot), findsWidgets);
    expect(find.byType(LxStars), findsOneWidget);
    expect(find.byKey(const Key('math-replay')), findsOneWidget);
  });
}
