import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/data/question_bank.dart';
import 'package:lelexue_physics/review/review_pairing.dart';
import 'package:lelexue_physics/review/review_session.dart';
import 'package:material_ui/material_ui.dart';

import 'support/knowledge_fixture.dart';
import 'support/review_texts_fixture.dart';

// PH-IN-81⑤：复习配对页截图（决定 0094）。390 宽，先配对一对、再配错一次，截图后配完。
void main() {
  testWidgets('PH-IN-81⑤ 复习配对页：配对一对后配错提示（golden 截图）', (tester) async {
    final bank = const QuestionBankLoader().parse(
      File('assets/pep/g8a/data/ch01-review.json').readAsStringSync(),
    );
    final names = kpNames('ch01');
    final kp = names.keys.first;
    final items = bank.items
        .where((i) => i.knowledgePoint == kp)
        .take(3)
        .toList();
    final card = ReviewCard(
      knowledgePointId: kp,
      title: names[kp]!,
      items: items,
    );
    var done = false;
    tester.view.physicalSize = const Size(390 * 3, 780 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        home: Scaffold(
          body: Padding(
            padding: const EdgeInsets.all(16),
            child: ReviewPairing(
              card: card,
              texts: testReviewTexts,
              onDone: () => done = true,
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.byKey(const Key('pair-q-0')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('pair-a-0')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('pair-q-1')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('pair-a-2')));
    await tester.pump();
    expect(find.byKey(const Key('pair-wrong')), findsOneWidget);
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/ph_in_81_review_pairing.png'),
    );
    await tester.tap(find.byKey(const Key('pair-a-1')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('pair-q-2')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('pair-a-2')));
    await tester.pump();
    expect(find.byKey(const Key('pair-done')), findsOneWidget);
    await tester.tap(find.byKey(const Key('pair-continue')));
    expect(done, isTrue);
  });
}
