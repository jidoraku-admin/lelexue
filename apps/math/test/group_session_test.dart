// MA-46-b：练习按一组约 5 分钟组织，一组做完可「再来一组」，随时可停。
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_math/mastery/mastery_tracker.dart';
import 'package:lelexue_math/unit01/judge.dart';
import 'package:lelexue_math/unit01/unit01_page.dart';
import 'package:material_ui/material_ui.dart';

final _items = [
  for (var i = 1; i <= 5; i++)
    Unit01Item(
      id: 'math.g3.v1.u01.k00$i',
      game: 'other_game',
      prompt: '第$i题',
      answer: '对',
      distractors: const ['错'],
    ),
];

Widget _app(List<Unit01Item> items, {MasteryTracker? tracker}) => MaterialApp(
  home: Scaffold(
    body: Unit01Page(
      items: items,
      groupSize: 2,
      showConcepts: false,
      tracker: tracker,
    ),
  ),
);

Future<void> _answerRight(WidgetTester tester) async {
  await tester.tap(find.byKey(const Key('option-对')));
  await tester.pump();
  await tester.tap(find.text('下一题'));
  await tester.pump();
}

void main() {
  testWidgets('一组 2 题：做完出现「再来一组」，再来后接着后面的题', (tester) async {
    final tracker = MasteryTracker();
    await tester.pumpWidget(_app(_items, tracker: tracker));
    for (var i = 1; i <= 2; i++) {
      expect(find.text('第$i题'), findsOneWidget);
      await _answerRight(tester);
    }
    expect(find.byKey(const Key('summary')), findsOneWidget);
    expect(find.text('再来一组（还剩 3 题，随时可停）'), findsOneWidget);
    // 已作答的进度已记入掌握度，不依赖做完整个单元。
    expect(tracker.totalAttempts, 2);
    await tester.tap(find.byKey(const Key('math-next-group')));
    await tester.pump();
    expect(find.text('第3题'), findsOneWidget);
  });

  testWidgets('最后一组做完不再出现「再来一组」', (tester) async {
    await tester.pumpWidget(_app(_items.sublist(0, 3)));
    await _answerRight(tester);
    await _answerRight(tester);
    await tester.tap(find.byKey(const Key('math-next-group')));
    await tester.pump();
    expect(find.text('第3题'), findsOneWidget);
    await _answerRight(tester);
    expect(find.byKey(const Key('summary')), findsOneWidget);
    expect(find.byKey(const Key('math-next-group')), findsNothing);
  });
}
