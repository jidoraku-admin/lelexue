// PH-IN-154：第二、四、五、六章 Boss 页打完到统一结算页，并经 PhysicsSettleScope 上报恰好一次。
// （第三章 Boss 见 ph_in_154_family_settle_test，第一章 Boss 见 ch01_boss_test。）
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/ch02_boss_page.dart';
import 'package:lelexue_physics/ch04_boss_page.dart';
import 'package:lelexue_physics/ch05_boss_page.dart';
import 'package:lelexue_physics/ch06_boss_page.dart';
import 'package:lelexue_physics/core/settle_scope.dart';
import 'package:lelexue_physics/data/ch02_boss_questions.dart';
import 'package:lelexue_physics/data/ch04_boss_questions.dart';
import 'package:lelexue_physics/data/ch05_boss_questions.dart';
import 'package:lelexue_physics/data/ch06_boss_questions.dart';
import 'package:lelexue_physics/data/question_bank.dart';
import 'package:lelexue_physics/physics_settlement.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart';

import 'support/knowledge_fixture.dart';
import 'support/settlement_expect.dart';

void main() {
  const dir = 'assets/pep/g8a/data';
  String data(String name) => File('$dir/$name.json').readAsStringSync();
  QuestionBank bank(String n) => const QuestionBankLoader().parse(data(n));

  Future<void> playAndExpectReported(
    WidgetTester t,
    Widget page,
    List<int> correct,
  ) async {
    await t.binding.setSurfaceSize(const Size(800, 3000));
    addTearDown(() => t.binding.setSurfaceSize(null));
    final calls = <int>[];
    await t.pumpWidget(
      MaterialApp(
        home: PhysicsSettleScope(
          onSettled: (r) => calls.add(r.length),
          child: page,
        ),
      ),
    );
    expect(calls, isEmpty);
    for (final c in correct) {
      final opt = find.byKey(Key('boss-option-$c'));
      await t.ensureVisible(opt);
      await t.tap(opt);
      await t.pump();
      final keyed = find.byKey(const Key('boss-next'));
      final next = keyed.evaluate().isNotEmpty
          ? keyed
          : find.byType(LxButton).last;
      await t.ensureVisible(next);
      await t.tap(next);
      await t.pump();
    }
    await t.pump();
    expect(find.byType(PhysicsSettlement), findsOneWidget);
    expectSettlementShown();
    expect(calls, hasLength(1), reason: '到结算页后应上报恰好一次');
    expect(calls.single, greaterThan(0));
  }

  testWidgets('第二章 Boss 答对到结算页并上报', (t) async {
    final d = Ch02BossQuestions.fromBank(bank('ch02-boss'), knowledgeTable);
    await playAndExpectReported(
      t,
      Ch02BossPage(questions: d.formal, reserve: d.reserve, texts: d.texts),
      [for (final q in d.formal) q.correctIndex],
    );
  });

  testWidgets('第四章 Boss 答对到结算页并上报', (t) async {
    final d = Ch04BossQuestions.fromBank(bank('ch04-boss'), knowledgeTable);
    await playAndExpectReported(
      t,
      Ch04BossPage(
        questions: d.formal,
        reserve: d.reserve,
        texts: Ch04BossTexts.parse(data('ch04-boss-page')),
      ),
      [for (final q in d.formal) q.correctIndex],
    );
  });

  testWidgets('第五章 Boss 答对到结算页并上报', (t) async {
    final d = Ch05BossQuestions.fromBank(bank('ch05-boss'), knowledgeTable);
    await playAndExpectReported(
      t,
      Ch05BossPage(questions: d.formal, reserve: d.reserve, texts: d.texts),
      [for (final q in d.formal) q.correctIndex],
    );
  });

  testWidgets('第六章 Boss 答对到结算页并上报', (t) async {
    final d = Ch06BossQuestions.fromBank(bank('ch06-boss'), knowledgeTable);
    await playAndExpectReported(
      t,
      Ch06BossPage(
        questions: d.formal,
        reserve: d.reserve,
        texts: Ch06BossTexts.parse(data('ch06-boss-page')),
      ),
      [for (final q in d.formal) q.correctIndex],
    );
  });
}
