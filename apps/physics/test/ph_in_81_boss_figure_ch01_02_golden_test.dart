import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/ch01_boss_page.dart';
import 'package:lelexue_physics/ch02_boss_page.dart';
import 'package:lelexue_physics/data/ch02_boss_questions.dart';
import 'package:lelexue_physics/data/question_bank.dart';
import 'package:material_ui/material_ui.dart';

import 'support/ch01_fixture.dart';
import 'support/knowledge_fixture.dart';

// PH-IN-81 ⑤（决定 0094）：第一、二章 Boss 页 golden，图里须能看到 Boss 形象。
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
  testWidgets('第一章 Boss 页 golden', (tester) async {
    await _pump(
      tester,
      Ch01BossPage(
        questions: ch01BossQuestions,
        reserve: ch01BossReserve,
        texts: ch01BossTexts,
      ),
    );
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/ph_in_81_boss_figure_ch01.png'),
    );
  });

  testWidgets('第二章 Boss 页 golden', (tester) async {
    final text = File('assets/pep/g8a/data/ch02-boss.json').readAsStringSync();
    final d = Ch02BossQuestions.fromBank(
      const QuestionBankLoader().parse(text),
      knowledgeTable,
    );
    await _pump(
      tester,
      Ch02BossPage(questions: d.formal, reserve: d.reserve, texts: d.texts),
    );
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/ph_in_81_boss_figure_ch02.png'),
    );
  });
}
