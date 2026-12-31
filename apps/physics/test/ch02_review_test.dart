import 'support/review_texts_fixture.dart';
import 'support/knowledge_fixture.dart';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/data/question_bank.dart';
import 'package:lelexue_physics/review/review_page.dart';
import 'package:lelexue_physics/review/review_schedule_book.dart';
import 'package:lelexue_physics/review/review_session.dart';
import 'package:material_ui/material_ui.dart';

// PH-205：第二章复习关数据、选题、与调度簿联调、界面标题。
QuestionBank _bank() =>
    const QuestionBankLoader().parse(File(ch02ReviewAsset).readAsStringSync());

void main() {
  test('数据：6 个知识点各至少 3 题（2 正式 + 备选，含 PH-IN-55 拓展题），均为选择题且有解释', () {
    final bank = _bank();
    for (final kp in kpNames('ch02').keys) {
      expect(bank.items.where((i) => i.knowledgePoint == kp).length,
          greaterThanOrEqualTo(3), reason: kp);
    }
    for (final it in bank.items) {
      expect(it.answerKind, 'choice');
      expect(it.explanation, isNotEmpty);
      expect(it.options.toSet().length, it.options.length);
    }
  });

  test('PH-202/203 解冻后核对：题目编号唯一，且不与应用关题干重复，音调与噪声点均覆盖', () {
    final bank = _bank();
    expect(bank.items.map((i) => i.id).toSet().length, bank.items.length);
    final app = jsonDecode(File('assets/pep/g8a/data/ch02-sound-application.json').readAsStringSync())
        as Map<String, dynamic>;
    final prompts = [for (final q in app['questions'] as List) (q as Map)['prompt'] as String];
    for (final it in bank.items) {
      expect(prompts.any((p) => it.stem.contains(p)), isFalse, reason: it.id);
    }
    for (final kp in ['physics.g8.v1.u02.k003', 'physics.g8.v1.u02.k006']) {
      expect(bank.items.where((i) => i.knowledgePoint == kp).length,
          greaterThanOrEqualTo(3), reason: kp);
    }
  });

  test('间隔复习联调：到期知识点生成复习卡，3 点 × 2 题', () {
    final book = PhysicsReviewBook();
    for (final kp in kpNames('ch02').keys.take(4)) {
      book.registerMastered(kp, DateTime(2026, 12, 10));
    }
    final s = ReviewSelector(_bank(), names: kpNames('ch02')).build(book.planToday(DateTime(2026, 12, 11)));
    expect(s.cards.length, 3);
    expect(s.cards.every((c) => c.items.length == 2), isTrue);
    expect(s.cards.first.title, isNot(startsWith('physics.')));
  });

  test('第一章选题器默认名称不变', () {
    expect(ReviewSelector(_bank(), names: kpNames('ch01')).names, kpNames('ch01'));
  });

  testWidgets('界面：可注入标题', (tester) async {
    await tester.pumpWidget(MaterialApp(
        home: ReviewPage(texts: testReviewTexts, 
            title: '第二章 复习', session: const ReviewSession([]), onFinished: (_) {})));
    expect(find.text('第二章 复习 · 练'), findsOneWidget);
  });

  testWidgets('复习页：满 20 分钟弹出休息提示，可关闭（0043 第 5 条）', (tester) async {
    await tester.pumpWidget(MaterialApp(
        home: ReviewPage(texts: testReviewTexts, session: const ReviewSession([]), onFinished: (_) {})));
    expect(find.byKey(const Key('rest-reminder')), findsNothing);
    for (var i = 0; i < 20; i++) {
      await tester.pump(const Duration(minutes: 1));
    }
    expect(find.byKey(const Key('rest-reminder')), findsOneWidget);
    await tester.tap(find.byKey(const Key('rest-reminder-dismiss')));
    await tester.pump();
    expect(find.byKey(const Key('rest-reminder')), findsNothing);
  });
}
