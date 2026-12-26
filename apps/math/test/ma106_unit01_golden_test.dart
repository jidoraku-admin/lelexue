// MA-106（决定 0094）：Unit01 基础练习点着答完到结算页的 golden 图——含乐乐、星级、下一步。
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_math/build/math_settlement.dart';
import 'package:lelexue_math/unit01/judge.dart';
import 'package:lelexue_math/unit01/unit01_page.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('基础练习答完到结算页 golden', (t) async {
    t.view.physicalSize = const Size(800, 1200);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: MathStepFlow(
            isLast: false,
            onNext: () {},
            child: Unit01Page(
              items: [
                Unit01Item(
                  id: 'math.g3.v1.u01.k001',
                  game: 'other_game',
                  prompt: '第1题',
                  answer: '对',
                  distractors: const ['错'],
                ),
              ],
              showConcepts: false,
            ),
          ),
        ),
      ),
    );
    await t.tap(find.byKey(const Key('option-对')));
    await t.pump();
    await t.tap(find.text('下一题'));
    await t.pumpAndSettle();
    expect(find.text('下一步'), findsOneWidget);
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/ma106_unit01_practice_settlement.png'),
    );
  });
}
