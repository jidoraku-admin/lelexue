import 'support/settlement_expect.dart';
import 'support/review_texts_fixture.dart';
import 'support/knowledge_fixture.dart';

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/data/question_bank.dart';
import 'package:lelexue_physics/review/review_page.dart';
import 'package:lelexue_physics/review/review_schedule_book.dart';
import 'package:lelexue_physics/review/review_session.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/spaced_review/spaced_review.dart';

// PH-113-b：复习题数据、选题与复习卡界面。
QuestionBank _bank() => const QuestionBankLoader().parse(
  File('assets/pep/g8a/data/ch01-review.json').readAsStringSync(),
);

final _k1 = kpNames('ch01').keys.elementAt(1 - 1);
final _k2 = kpNames('ch01').keys.elementAt(2 - 1);
final _k3 = kpNames('ch01').keys.elementAt(3 - 1);
final _k4 = kpNames('ch01').keys.elementAt(4 - 1);

DailyReviewPlan _plan(List<String> ids) =>
    DailyReviewPlan(knowledgePointIds: ids, overflow: 0);

/// 配对巩固：按「题→它的答案」逐对点完，再点继续。
Future<void> _doPairing(WidgetTester tester, ReviewCard card) async {
  expect(find.byKey(const Key('pair-title')), findsOneWidget);
  for (var i = 0; i < card.pairItems.length; i++) {
    await tester.tap(find.byKey(Key('pair-q-$i')));
    await tester.pump();
    await tester.tap(find.byKey(Key('pair-a-$i')));
    await tester.pump();
  }
  expect(find.byKey(const Key('pair-done')), findsOneWidget);
  await tester.tap(find.byKey(const Key('pair-continue')));
  await tester.pump();
}

void main() {
  test('数据：4 个知识点各至少 2 道选择题（含拓展题），均有解释', () {
    final bank = _bank();
    expect(bank.items.length, 20);
    for (final kp in kpNames('ch01').keys) {
      expect(
        bank.items.where((i) => i.knowledgePoint == kp).length,
        greaterThanOrEqualTo(2),
        reason: kp,
      );
    }
    for (final it in bank.items) {
      expect(it.answerKind, 'choice');
      expect(it.explanation, isNotEmpty);
      expect(it.options.toSet().length, it.options.length);
    }
  });

  test('每次 3 个知识点 × 2 题；任务排在前面的优先', () {
    final s = ReviewSelector(
      _bank(),
      names: kpNames('ch01'),
    ).build(_plan([_k4, _k2, _k1, _k3]));
    expect(s.cards.map((c) => c.knowledgePointId), [_k4, _k2, _k1]);
    expect(s.cards.every((c) => c.items.length == 2), isTrue);
    expect(s.cards.first.title, '参照物');
  });

  test('没有题的知识点被跳过；空任务得到空复习', () {
    final s = ReviewSelector(
      _bank(),
      names: kpNames('ch01'),
    ).build(_plan(['physics.g8.v1.u99.k001', _k3]));
    expect(s.cards.map((c) => c.knowledgePointId), [_k3]);
    expect(
      ReviewSelector(_bank(), names: kpNames('ch01')).build(_plan([])).isEmpty,
      isTrue,
    );
  });

  test('做错过的题优先；复习题接口按题号返回', () {
    final sel = ReviewSelector(
      _bank(),
      names: kpNames('ch01'),
      questionsPerPoint: 1,
    );
    final second = _bank().items.where((i) => i.knowledgePoint == _k2).last;
    final ids = sel.provider(
      knowledgePointId: _k2,
      wrongQuestionIds: {second.id},
      count: 1,
    );
    expect(ids, [second.id]);
    expect(
      sel
          .provider(knowledgePointId: _k2, wrongQuestionIds: {}, count: 5)
          .length,
      2,
    );
  });

  test('与复习调度簿联调：到期知识点生成复习卡', () {
    final book = PhysicsReviewBook()
      ..registerMastered(_k1, DateTime(2026, 12, 10))
      ..registerMastered(_k3, DateTime(2026, 12, 10));
    final plan = book.planToday(DateTime(2026, 12, 11));
    final s = ReviewSelector(_bank(), names: kpNames('ch01')).build(plan);
    expect(s.cards.map((c) => c.knowledgePointId).toSet(), {_k1, _k3});
  });

  testWidgets('界面：逐题作答、答后显示解释，结束回传每点答对数', (tester) async {
    final session = ReviewSelector(
      _bank(),
      names: kpNames('ch01'),
    ).build(_plan([_k2, _k4]));
    List<ReviewCardResult>? got;
    await tester.pumpWidget(
      MaterialApp(
        home: ReviewPage(
          texts: testReviewTexts,
          session: session,
          onFinished: (r) => got = r,
        ),
      ),
    );
    expect(find.byKey(const Key('review-card-title')), findsOneWidget);
    for (final card in session.cards) {
      for (final it in card.items) {
        // 第一张卡全答对，第二张卡全选错。
        final right = card.knowledgePointId == _k2;
        final pick = right
            ? it.correctIndex!
            : List.generate(
                it.options.length,
                (i) => i,
              ).firstWhere((i) => i != it.correctIndex);
        await tester.tap(find.byKey(Key('review-option-$pick')));
        await tester.pump();
        expect(find.byKey(const Key('review-explanation')), findsOneWidget);
        await tester.tap(find.byKey(const Key('review-next')));
        await tester.pump();
      }
      await _doPairing(tester, card);
    }
    await tester.pump();
    expect(got, isNotNull);
    expect(got!.map((r) => (r.knowledgePointId, r.correct, r.total)), [
      (_k2, 2, 2),
      (_k4, 0, 2),
    ]);
    expect(find.text('复习完成'), findsOneWidget);
    expectSettlementShown(); // PH-IN-83：走到结算页能看到乐乐、星级、回到课

    // 错题回收小关：2 道错题集中重闯。
    await tester.tap(find.byKey(const Key('review-recycle')));
    await tester.pumpAndSettle();
    expect(find.text('第 1 / 2 题'), findsOneWidget);
    for (var n = 0; n < 2; n++) {
      await tester.tap(find.byKey(const Key('recycle-option-0')));
      await tester.pump();
      expect(find.byKey(const Key('recycle-explanation')), findsOneWidget);
      await tester.tap(find.byKey(const Key('recycle-next')));
      await tester.pump();
    }
    expect(find.byKey(const Key('recycle-done')), findsOneWidget);
  });

  testWidgets('界面：全答对时不出现错题回收入口', (tester) async {
    final session = ReviewSelector(
      _bank(),
      names: kpNames('ch01'),
    ).build(_plan([_k2]));
    await tester.pumpWidget(
      MaterialApp(
        home: ReviewPage(
          texts: testReviewTexts,
          session: session,
          onFinished: (_) {},
        ),
      ),
    );
    for (final it in session.cards.first.items) {
      await tester.tap(find.byKey(Key('review-option-${it.correctIndex!}')));
      await tester.pump();
      await tester.tap(find.byKey(const Key('review-next')));
      await tester.pump();
    }
    await _doPairing(tester, session.cards.first);
    expect(find.byKey(const Key('review-recycle')), findsNothing);
  });

  testWidgets('配对：配错只提示不算对，配对成功才出继续', (tester) async {
    final session = ReviewSelector(
      _bank(),
      names: kpNames('ch01'),
    ).build(_plan([_k2]));
    final card = session.cards.first;
    await tester.pumpWidget(
      MaterialApp(
        home: ReviewPage(
          texts: testReviewTexts,
          session: session,
          onFinished: (_) {},
        ),
      ),
    );
    for (final it in card.items) {
      await tester.tap(find.byKey(Key('review-option-${it.correctIndex!}')));
      await tester.pump();
      await tester.tap(find.byKey(const Key('review-next')));
      await tester.pump();
    }
    expect(find.byKey(const Key('pair-continue')), findsNothing);
    final answers = [for (final it in card.pairItems) it.options[it.correctIndex!]];
    expect(answers[0] == answers[1], isFalse);
    await tester.tap(find.byKey(const Key('pair-q-0')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('pair-a-1')));
    await tester.pump();
    expect(find.byKey(const Key('pair-wrong')), findsOneWidget);
    expect(find.byKey(const Key('pair-continue')), findsNothing);
    await _doPairing(tester, card);
    expect(find.text('复习完成'), findsOneWidget);
  });

  test('配对巩固用同知识点里没答过的题，题库不够才退回原题（PH-IN-168）', () {
    final s = ReviewSelector(_bank(), names: kpNames('ch01'))
        .build(_plan([_k1, _k3, _k4]));
    for (final c in s.cards) {
      final asked = {for (final it in c.items) it.id};
      expect(c.pairItems.length, 2);
      expect(c.pairItems.any((it) => asked.contains(it.id)), isFalse,
          reason: '${c.knowledgePointId} 配对题不应是刚答过的题');
    }
    final small = ReviewSelector(_bank(), names: kpNames('ch01'))
        .build(_plan([_k2]));
    expect(small.cards.single.pairItems.map((e) => e.id),
        small.cards.single.items.map((e) => e.id));
  });

  testWidgets('界面：无到期知识点时给出提示', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: ReviewPage(
          texts: testReviewTexts,
          session: const ReviewSession([]),
          onFinished: (_) {},
        ),
      ),
    );
    expect(find.text('今天没有需要复习的知识点。'), findsOneWidget);
  });
}
