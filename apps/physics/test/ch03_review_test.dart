import 'support/review_texts_fixture.dart';
import 'support/knowledge_fixture.dart';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/data/question_bank.dart';
import 'package:lelexue_physics/review/review_page.dart';
import 'package:lelexue_physics/review/review_schedule_book.dart';
import 'package:lelexue_physics/review/review_session.dart';
import 'package:material_ui/material_ui.dart';

// PH-306：第三章复习关数据、选题、与调度簿联调、界面标题。
QuestionBank _bank() =>
    const QuestionBankLoader().parse(File(ch03ReviewAsset).readAsStringSync());

void main() {
  test('数据：4 个知识点各至少 3 题（2 正式 + 备选，含 PH-IN-50 补题），均为选择题且有解释', () {
    final bank = _bank();
    for (final kp in kpNames('ch03').keys) {
      expect(bank.items.where((i) => i.knowledgePoint == kp).length,
          greaterThanOrEqualTo(3), reason: kp);
    }
    for (final it in bank.items) {
      expect(it.answerKind, 'choice');
      expect(it.explanation, isNotEmpty);
      expect(it.options.toSet().length, it.options.length);
    }
  });

  test('间隔复习联调：到期知识点生成复习卡，3 点 × 2 题', () {
    final book = PhysicsReviewBook();
    for (final kp in kpNames('ch03').keys.take(3)) {
      book.registerMastered(kp, DateTime(2026, 12, 10));
    }
    final s = ReviewSelector(_bank(), names: kpNames('ch03')).build(book.planToday(DateTime(2026, 12, 11)));
    expect(s.cards.length, 3);
    expect(s.cards.every((c) => c.items.length == 2), isTrue);
    expect(s.cards.first.title, isNot(startsWith('physics.')));
  });

  testWidgets('界面：可注入标题', (tester) async {
    await tester.pumpWidget(MaterialApp(
        home: ReviewPage(texts: testReviewTexts, 
            title: '第三章 复习', session: const ReviewSession([]), onFinished: (_) {})));
    expect(find.text('第三章 复习 · 练'), findsOneWidget);
  });
}
