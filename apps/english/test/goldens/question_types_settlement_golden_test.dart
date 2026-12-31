import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/domain/choose_question.dart';
import 'package:lelexue_english/domain/dialogue_question.dart';
import 'package:lelexue_english/domain/passage_question.dart';
import 'package:lelexue_english/domain/transform_question.dart';
import 'package:lelexue_english/ui/choose_page.dart';
import 'package:lelexue_english/ui/dialogue_page.dart';
import 'package:lelexue_english/ui/passage_page.dart';
import 'package:lelexue_english/ui/transform_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart' show Mascot;

/// EN-T-400：四类题型页统一结算页 golden（决定 0094）——390 宽答完题走到结算页再截图，图里应见乐乐、星级、下一步。
String _bankText(String name) =>
    File('assets/data/pep/question_bank/$name').readAsStringSync();

Future<void> _open(WidgetTester tester, Widget page) async {
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = const Size(390, 900);
  await tester.pumpWidget(MaterialApp(home: Scaffold(body: page)));
}

void _expectSettlement() {
  expect(find.byType(Mascot), findsOneWidget);
  expect(find.byIcon(Icons.star_rounded), findsWidgets);
  expect(find.textContaining('一组'), findsOneWidget);
  expect(find.text('回到课'), findsOneWidget);
}

Future<void> _shot(String name) => expectLater(
  find.byType(MaterialApp),
  matchesGoldenFile('goldens/$name.png'),
);

void main() {
  testWidgets('选择题结算页', (tester) async {
    final qs = parseChooseBank(_bankText('unit1_choose.json')).take(2).toList();
    await _open(tester, ChoosePage(questions: qs));
    for (final q in qs) {
      await tester.tap(find.byKey(Key('ch-option-${q.answerIndex}')));
      await tester.pump();
      await tester.tap(find.byKey(const Key('chp-next')));
      await tester.pump();
    }
    expect(find.byKey(const Key('chp-done')), findsOneWidget);
    _expectSettlement();
    await _shot('choose_settlement');
  });

  testWidgets('补全对话结算页', (tester) async {
    final qs = parseDialogueBank(_bankText('unit1_complete_dialogue.json'))
        .take(2)
        .toList();
    await _open(tester, DialoguePage(questions: qs));
    for (final q in qs) {
      await tester.tap(find.byKey(Key('dl-option-${q.answerIndex}')));
      await tester.pump();
      await tester.tap(find.byKey(const Key('dlp-next')));
      await tester.pump();
    }
    expect(find.byKey(const Key('dlp-done')), findsOneWidget);
    _expectSettlement();
    await _shot('dialogue_settlement');
  });

  testWidgets('短文判断结算页', (tester) async {
    final qs = parsePassageBank(_bankText('unit1_judge_passage.json'))
        .take(2)
        .toList();
    await _open(tester, PassagePage(questions: qs));
    for (final q in qs) {
      await tester.tap(find.byKey(Key('ps-option-${q.answerIndex}')));
      await tester.pump();
      await tester.tap(find.byKey(const Key('psp-next')));
      await tester.pump();
    }
    expect(find.byKey(const Key('psp-done')), findsOneWidget);
    _expectSettlement();
    await _shot('passage_settlement');
  });

  testWidgets('句型转换结算页', (tester) async {
    final qs = parseTransformBank(_bankText('unit1_transform.json'))
        .where((q) => !q.isSequence)
        .take(2)
        .toList();
    await _open(tester, TransformPage(questions: qs));
    for (final q in qs) {
      await tester.enterText(
        find.byKey(const Key('tf-input')),
        q.accepted!.first,
      );
      await tester.pump();
      await tester.tap(find.byKey(const Key('tf-submit')));
      await tester.pump();
      await tester.tap(find.byKey(const Key('tfp-next')));
      await tester.pump();
    }
    expect(find.byKey(const Key('tfp-done')), findsOneWidget);
    _expectSettlement();
    await _shot('transform_settlement');
  });
}
