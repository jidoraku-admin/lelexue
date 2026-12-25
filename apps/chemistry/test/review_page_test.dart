import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chemistry/content/question.dart';
import 'package:lelexue_chemistry/scoring/chemistry_scoring.dart';
import 'package:lelexue_chemistry/slices/review/review_page.dart';
import 'package:shared/core/core.dart';
import 'package:shared/widgets/widgets.dart';

const _kp = 'chemistry.g9.v1.u01.k001';

Question _q(String id, int level) => Question(
  id: id,
  knowledgePointId: _kp,
  level: level,
  prompt: '题目 $id',
  options: const ['甲', '乙', '丙'],
  answerIndex: 1,
  explanation: '原理解释 $id',
);

/// 2★ 在 2020 年已达到，间隔 1 小时，复习已到期。
ChemistryScoring _dueScoring() {
  final scoring = ChemistryScoring(
    userId: UserId('test-user'),
    reviewInterval: const Duration(hours: 1),
  );
  for (var i = 1; i <= 5; i++) {
    scoring.recordAnswer(
      knowledgePointId: _kp,
      level: 2,
      correct: true,
      answeredAt: DateTime.utc(2020, 1, 1),
      questionId: 'q$i',
    );
  }
  return scoring;
}

void main() {
  testWidgets('答错：显示正确答案与原理解释，不通过、不扣分', (tester) async {
    final scoring = _dueScoring();
    scoring.drainPendingMastery(); // 清除 2★ 的掌握草稿，只看复习产生的记录
    final review = _q('r1', 2);
    await tester.pumpWidget(
      MaterialApp(
        home: ReviewPage(question: review, scoring: scoring),
      ),
    );

    await tester.tap(find.text('甲'));
    await tester.pump();

    expect(find.text('再想想。正确答案是：乙'), findsOneWidget);
    expect(find.text('原理解释 r1'), findsOneWidget);
    expect(find.byKey(const Key('review-guide-wrong')), findsOneWidget);
    expect(scoring.isReviewPassed(_kp), isFalse);
    expect(scoring.drainPendingMastery(), isEmpty);
  });

  testWidgets('答对：计为通过一次', (tester) async {
    final scoring = _dueScoring();
    await tester.pumpWidget(
      MaterialApp(
        home: ReviewPage(question: _q('r1', 2), scoring: scoring),
      ),
    );

    await tester.tap(find.text('乙'));
    await tester.pump();

    expect(find.text('答对了，复查通过。'), findsOneWidget);
    expect(find.byKey(const Key('review-guide-wrong')), findsNothing);
    expect(scoring.isReviewPassed(_kp), isTrue);
  });

  testWidgets('作答后选项不可再选', (tester) async {
    final scoring = _dueScoring();
    await tester.pumpWidget(
      MaterialApp(
        home: ReviewPage(question: _q('r1', 2), scoring: scoring),
      ),
    );

    await tester.tap(find.text('甲'));
    await tester.pump();
    await tester.tap(find.text('乙'));
    await tester.pump();

    expect(scoring.isReviewPassed(_kp), isFalse);
  });

  testWidgets('走到结算页：看到乐乐、星级、下一步', (tester) async {
    final scoring = _dueScoring();
    await tester.pumpWidget(
      MaterialApp(
        home: ReviewPage(question: _q('r1', 2), scoring: scoring),
      ),
    );
    await tester.tap(find.text('乙'));
    await tester.pump();
    await tester.tap(find.text('完成'));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('chem-settlement')), findsOneWidget);
    expect(find.byType(Mascot), findsOneWidget);
    expect(find.byType(LxStars), findsOneWidget);
    expect(find.text('下一步'), findsOneWidget);
  });
}
