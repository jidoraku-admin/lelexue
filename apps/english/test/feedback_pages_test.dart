import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/domain/dialogue_question.dart';
import 'package:lelexue_english/domain/passage_question.dart';
import 'package:lelexue_english/domain/transform_question.dart';
import 'package:lelexue_english/ui/dialogue_page.dart';
import 'package:lelexue_english/ui/feedback_button.dart';
import 'package:lelexue_english/ui/passage_page.dart';
import 'package:lelexue_english/ui/transform_page.dart';
import 'package:material_ui/material_ui.dart';

/// WBS 25.8（EN-T-215）：2.6 错题反馈按钮接入改写、对话、阅读题页面。
void main() {
  Widget host(Widget w) => MaterialApp(home: Scaffold(body: w));
  String bank(String f) =>
      File('assets/data/pep/question_bank/$f').readAsStringSync();

  testWidgets('阅读题答题后出现反馈按钮', (tester) async {
    final qs = parsePassageBank(bank('unit1_judge_passage.json'))
        .take(1)
        .toList();
    await tester.pumpWidget(host(PassagePage(questions: qs)));
    expect(find.byType(FeedbackButton), findsNothing);
    await tester.tap(find.byKey(Key('ps-option-${qs[0].answerIndex}')));
    await tester.pump();
    expect(
      tester.widget<FeedbackButton>(find.byType(FeedbackButton)).questionId,
      qs[0].id,
    );
  });

  testWidgets('对话题答题后出现反馈按钮', (tester) async {
    final qs = parseDialogueBank(bank('unit1_complete_dialogue.json'))
        .take(1)
        .toList();
    await tester.pumpWidget(host(DialoguePage(questions: qs)));
    expect(find.byType(FeedbackButton), findsNothing);
    await tester.tap(find.byKey(Key('dl-option-${qs[0].answerIndex}')));
    await tester.pump();
    expect(
      tester.widget<FeedbackButton>(find.byType(FeedbackButton)).questionId,
      qs[0].id,
    );
  });

  testWidgets('改写题提交后出现反馈按钮', (tester) async {
    final q = parseTransformBank(bank('unit1_transform.json'))
        .firstWhere((q) => !q.isSequence);
    await tester.pumpWidget(host(TransformPage(questions: [q])));
    expect(find.byType(FeedbackButton), findsNothing);
    await tester.enterText(
      find.byKey(const Key('tf-input')),
      q.accepted!.first,
    );
    await tester.pump();
    await tester.tap(find.byKey(const Key('tf-submit')));
    await tester.pump();
    expect(
      tester.widget<FeedbackButton>(find.byType(FeedbackButton)).questionId,
      q.id,
    );
  });
}
