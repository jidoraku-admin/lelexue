import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/ch03_boss_page.dart';
import 'package:lelexue_physics/data/ch03_boss_questions.dart';
import 'package:lelexue_physics/data/question_bank.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('Boss 页可看雾凇故事，并可跳过', (tester) async {
    final text = File('assets/data/ch03-boss.json').readAsStringSync();
    final data = Ch03BossQuestions.fromBank(const QuestionBankLoader().parse(text));
    await tester.pumpWidget(MaterialApp(
      home: Ch03BossPage(questions: data.formal, reserve: data.reserve),
    ));
    await tester.tap(find.byKey(const Key('frost-story-open')));
    await tester.pump();
    expect(find.textContaining('1 / 4'), findsOneWidget);
    await tester.tap(find.text('跳过'));
    await tester.pumpAndSettle();
    expect(find.textContaining('1 / 4'), findsNothing);
  });
}
