import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/ch03_boss_page.dart';
import 'package:lelexue_physics/data/ch03_boss_questions.dart';
import 'package:lelexue_physics/data/question_bank.dart';
import 'package:material_ui/material_ui.dart';

import 'support/knowledge_fixture.dart';

// PH-IN-81 ⑤：第三章 Boss 页有形象（第四至六章同样接入 BossFigure）。
void main() {
  testWidgets('第三章 Boss 页显示 Boss 形象', (tester) async {
    final text = File('assets/pep/g8a/data/ch03-boss.json').readAsStringSync();
    final d = Ch03BossQuestions.fromBank(
      const QuestionBankLoader().parse(text),
      knowledgeTable,
    );
    tester.view.physicalSize = const Size(800, 3000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        home: Ch03BossPage(
          questions: d.formal,
          reserve: d.reserve,
          texts: d.texts,
        ),
      ),
    );
    expect(find.byKey(const Key('boss-figure')), findsOneWidget);
  });
}
