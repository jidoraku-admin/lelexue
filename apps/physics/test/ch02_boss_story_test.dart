import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/ch02_boss_page.dart';
import 'package:lelexue_physics/data/ch02_boss_questions.dart';
import 'package:lelexue_physics/data/question_bank.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('Boss 页可看回声故事第 4 段，并可跳过', (tester) async {
    final text = File('assets/data/ch02-boss.json').readAsStringSync();
    final data = Ch02BossQuestions.fromBank(const QuestionBankLoader().parse(text));
    await tester.pumpWidget(MaterialApp(
      home: Ch02BossPage(questions: data.formal, reserve: data.reserve),
    ));
    await tester.tap(find.byKey(const Key('echo-story-open')));
    await tester.pump();
    expect(find.textContaining('安静下来'), findsOneWidget);
    await tester.tap(find.text('跳过'));
    await tester.pumpAndSettle();
    expect(find.textContaining('安静下来'), findsNothing);
  });
}
