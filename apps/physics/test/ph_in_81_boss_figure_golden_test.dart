import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/ch03_boss_page.dart';
import 'package:lelexue_physics/ch04_boss_page.dart';
import 'package:lelexue_physics/ch05_boss_page.dart';
import 'package:lelexue_physics/ch06_boss_page.dart';
import 'package:lelexue_physics/data/ch03_boss_questions.dart';
import 'package:lelexue_physics/data/ch04_boss_questions.dart';
import 'package:lelexue_physics/data/ch05_boss_questions.dart';
import 'package:lelexue_physics/data/ch06_boss_questions.dart';
import 'package:lelexue_physics/data/question_bank.dart';
import 'package:material_ui/material_ui.dart';

import 'support/knowledge_fixture.dart';

// PH-IN-81 ⑤（决定 0094）：第三至六章 Boss 页 golden，图里须能看到 Boss 形象。
String _read(String name) =>
    File('assets/pep/g8a/data/$name').readAsStringSync();

QuestionBank _bank(String name) =>
    const QuestionBankLoader().parse(_read(name));

Future<void> _pump(WidgetTester tester, Widget page) async {
  tester.view.physicalSize = const Size(800, 1400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(debugShowCheckedModeBanner: false, home: page),
  );
  await tester.pump();
  expect(find.byKey(const Key('boss-figure')), findsOneWidget);
}

void main() {
  testWidgets('第三章 Boss 页 golden', (tester) async {
    final d =
        Ch03BossQuestions.fromBank(_bank('ch03-boss.json'), knowledgeTable);
    await _pump(
      tester,
      Ch03BossPage(questions: d.formal, reserve: d.reserve, texts: d.texts),
    );
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/ph_in_81_boss_figure_ch03.png'),
    );
  });

  testWidgets('第四章 Boss 页 golden', (tester) async {
    final d =
        Ch04BossQuestions.fromBank(_bank('ch04-boss.json'), knowledgeTable);
    await _pump(
      tester,
      Ch04BossPage(
        questions: d.formal,
        reserve: d.reserve,
        texts: Ch04BossTexts.parse(_read('ch04-boss-page.json')),
      ),
    );
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/ph_in_81_boss_figure_ch04.png'),
    );
  });

  testWidgets('第五章 Boss 页 golden', (tester) async {
    final d =
        Ch05BossQuestions.fromBank(_bank('ch05-boss.json'), knowledgeTable);
    await _pump(
      tester,
      Ch05BossPage(questions: d.formal, reserve: d.reserve, texts: d.texts),
    );
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/ph_in_81_boss_figure_ch05.png'),
    );
  });

  testWidgets('第六章 Boss 页 golden', (tester) async {
    final d =
        Ch06BossQuestions.fromBank(_bank('ch06-boss.json'), knowledgeTable);
    await _pump(
      tester,
      Ch06BossPage(
        questions: d.formal,
        reserve: d.reserve,
        texts: Ch06BossTexts.parse(_read('ch06-boss-page.json')),
      ),
    );
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/ph_in_81_boss_figure_ch06.png'),
    );
  });
}
