import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/domain/choose_question.dart';
import 'package:lelexue_english/ui/choose_page.dart';
import 'package:lelexue_english/ui/feedback_button.dart';
import 'package:material_ui/material_ui.dart';

/// WBS 25.8（EN-T-215）：2.6 错题反馈按钮接入选择题页面。
void main() {
  testWidgets('答题出现反馈后可见「题目有问题？」，点开可选原因', (tester) async {
    final qs = parseChooseBank(
      File('assets/data/pep/question_bank/unit1_choose.json')
          .readAsStringSync(),
    ).take(1).toList();
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: ChoosePage(questions: qs)),
      ),
    );
    expect(find.byType(FeedbackButton), findsNothing);
    await tester.tap(find.byKey(Key('ch-option-${qs[0].answerIndex}')));
    await tester.pump();
    final btn = tester.widget<FeedbackButton>(find.byType(FeedbackButton));
    expect(btn.questionId, qs[0].id);
    await tester.tap(find.byKey(const Key('feedback-button')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('feedback-wrongAnswer')), findsOneWidget);
  });
}
