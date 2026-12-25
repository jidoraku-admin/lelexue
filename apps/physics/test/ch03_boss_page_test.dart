import 'support/knowledge_fixture.dart';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/physics_settlement.dart';
import 'package:lelexue_physics/ch03_boss_page.dart';
import 'package:lelexue_physics/data/ch03_boss_questions.dart';
import 'package:lelexue_physics/data/question_bank.dart';
import 'package:material_ui/material_ui.dart';

Ch03BossQuestions _load() {
  final text = File('assets/pep/g8a/data/ch03-boss.json').readAsStringSync();
  return Ch03BossQuestions.fromBank(const QuestionBankLoader().parse(text), knowledgeTable);
}

Future<void> _pump(WidgetTester tester, Ch03BossQuestions d) async {
  tester.view.physicalSize = const Size(800, 3000);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      home: Ch03BossPage(questions: d.formal, reserve: d.reserve, texts: d.texts),
    ),
  );
}

void main() {
  testWidgets('全部答对：击败 Boss', (tester) async {
    final d = _load();
    await _pump(tester, d);
    for (final q in d.formal) {
      await tester.tap(
        find.byKey(Key('boss-option-${q.correctIndex}')),
      );
      await tester.pump();
      await tester.tap(find.byKey(const Key('boss-next')));
      await tester.pump();
    }
    expect(find.byType(PhysicsSettlement), findsOneWidget);
    expect(find.textContaining('击败 Boss', skipOffstage: false), findsOneWidget);
  });

  testWidgets('全部答错：标出薄弱点，补救后可再次挑战', (tester) async {
    final d = _load();
    await _pump(tester, d);
    for (final q in d.formal) {
      final wrong = (q.correctIndex + 1) % q.options.length;
      await tester.tap(find.byKey(Key('boss-option-$wrong')));
      await tester.pump();
      await tester.tap(find.byKey(const Key('boss-next')));
      await tester.pump();
    }
    expect(find.textContaining('Boss 未被击败'), findsOneWidget);
    expect(find.textContaining('薄弱知识点'), findsWidgets);
    await tester.tap(find.byKey(const Key('boss-remediate')));
    await tester.pump();
    for (var i = 0; i < 4; i++) {
      final q = d.reserve.values.firstWhere(
        (r) => find.text(r.prompt).evaluate().isNotEmpty,
      );
      await tester.tap(
        find.byKey(Key('rem-option-${q.correctIndex}')),
      );
      await tester.pump();
      await tester.tap(find.text('下一题'));
      await tester.pump();
    }
    expect(find.byKey(const Key('boss-retry')), findsOneWidget);
  });
}
