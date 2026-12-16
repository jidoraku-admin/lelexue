import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/data/question_bank.dart';
import 'package:lelexue_physics/review/review_page.dart';
import 'package:lelexue_physics/review/review_session.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/spaced_review/spaced_review.dart';

// PH-IN-18：复习结束后的「错题回收小关」。
void main() {
  final bank = const QuestionBankLoader().parse(
    File('assets/data/ch01-review.json').readAsStringSync(),
  );
  final session = Ch01ReviewSelector(bank).build(
    const DailyReviewPlan(
      knowledgePointIds: ['physics.g8.v1.u01.k002'],
      overflow: 0,
    ),
  );

  Future<void> answer(
    WidgetTester t,
    BankItem it, {
    required bool right,
  }) async {
    final pick = right
        ? it.correctIndex!
        : List.generate(
            it.options.length,
            (i) => i,
          ).firstWhere((i) => i != it.correctIndex);
    await t.tap(find.byKey(Key('review-option-$pick')));
    await t.pump();
    await t.tap(find.byKey(const Key('review-next')));
    await t.pump();
  }

  testWidgets('做错的题进入回收小关，重闯不改写已回传结果', (t) async {
    var reports = 0;
    await t.pumpWidget(
      MaterialApp(
        home: ReviewPage(session: session, onFinished: (_) => reports++),
      ),
    );
    final items = session.cards.first.items;
    await answer(t, items[0], right: false);
    await answer(t, items[1], right: true);
    await t.pump();
    expect(find.byKey(const Key('review-recycle')), findsOneWidget);
    await t.tap(find.byKey(const Key('review-recycle')));
    await t.pump();
    expect(find.textContaining('错题回收 1 / 1'), findsOneWidget);
    await answer(t, items[0], right: true);
    expect(find.byKey(const Key('review-recycle-done')), findsOneWidget);
    expect(reports, 1);
  });

  testWidgets('全对时不出现回收入口', (t) async {
    await t.pumpWidget(
      MaterialApp(
        home: ReviewPage(session: session, onFinished: (_) {}),
      ),
    );
    for (final it in session.cards.first.items) {
      await answer(t, it, right: true);
    }
    await t.pump();
    expect(find.byKey(const Key('review-recycle')), findsNothing);
  });
}
