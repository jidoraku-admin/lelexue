// MA-106：Unit01 基础练习结算页有「下一步」，点了触发课内流转。
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_math/build/math_settlement.dart';
import 'package:lelexue_math/unit01/judge.dart';
import 'package:lelexue_math/unit01/unit01_page.dart';
import 'package:material_ui/material_ui.dart';

final _items = [
  Unit01Item(
    id: 'math.g3.v1.u01.k001',
    game: 'other_game',
    prompt: '第1题',
    answer: '对',
    distractors: const ['错'],
  ),
];

void main() {
  testWidgets('基础练习走到结算页能看到下一步并点得动', (tester) async {
    var next = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: MathStepFlow(
            isLast: false,
            onNext: () => next++,
            child: Unit01Page(items: _items, showConcepts: false),
          ),
        ),
      ),
    );
    await tester.tap(find.byKey(const Key('option-对')));
    await tester.pump();
    await tester.tap(find.text('下一题'));
    await tester.pump();
    await tester.tap(find.byKey(const Key('math-step-next')));
    expect(next, 1);
  });
}
