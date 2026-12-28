// PH-IN-154：按模板族逐族「打到结束 → 出现统一结算页 → 外层收到上报回调」。
// 每个玩法都包在 PhysicsSettleScope 里，回调与 entry.dart 的 _gameSettled 同一出口。
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/ch03_boss_page.dart';
import 'package:lelexue_physics/ch03_sublimation_page.dart';
import 'package:lelexue_physics/ch03_sublimation_questions.dart';
import 'package:lelexue_physics/ch03_temperature_page.dart';
import 'package:lelexue_physics/ch05_lens_concept_page.dart';
import 'package:lelexue_physics/core/settle_scope.dart';
import 'package:lelexue_physics/data/ch03_boss_questions.dart';
import 'package:lelexue_physics/data/choice_level.dart';
import 'package:lelexue_physics/data/question_bank.dart';
import 'package:lelexue_physics/p3_uniform_page.dart';
import 'package:lelexue_physics/physics_settlement.dart';
import 'package:lelexue_physics/templates/t1_param/pitch_console_page.dart';
import 'package:material_ui/material_ui.dart';

import 'support/ch01_fixture.dart';
import 'support/knowledge_fixture.dart';
import 'support/settlement_expect.dart';

ChoiceLevel _load(String name) => const ChoiceLevelLoader().parseLevel(
  File('assets/pep/g8a/data/$name.json').readAsStringSync(),
);

Widget _scoped(List<int> calls, Widget child) => MaterialApp(
  home: PhysicsSettleScope(onSettled: (r) => calls.add(r.length), child: child),
);

void _expectReportedOnce(List<int> calls) {
  expect(find.byType(PhysicsSettlement), findsOneWidget);
  expectSettlementShown();
  expect(calls, hasLength(1), reason: '到结算页后应上报恰好一次');
  expect(calls.single, greaterThan(0));
}

void main() {
  testWidgets('概念选择族：温度概念关打完上报', (tester) async {
    final calls = <int>[];
    final level = _load('ch03-temperature-concept');
    await tester.pumpWidget(_scoped(calls, Ch03TemperaturePage(level: level)));
    expect(calls, isEmpty);
    for (final q in level.questions) {
      await tester.tap(find.byKey(Key('ch3s1-option-${q.correctIndex}')));
      await tester.pump();
      await tester.tap(find.text('下一题'));
      await tester.pump();
    }
    _expectReportedOnce(calls);
  });

  testWidgets('概念选择族：透镜概念关打完上报', (tester) async {
    final calls = <int>[];
    final level = _load('ch05-lens-concept');
    await tester.pumpWidget(_scoped(calls, Ch05LensConceptPage(level: level)));
    for (final q in level.questions) {
      await tester.tap(find.byKey(Key('ch5s1-option-${q.correctIndex}')));
      await tester.pump();
      await tester.tap(find.text('下一题'));
      await tester.pump();
    }
    _expectReportedOnce(calls);
  });

  testWidgets('排序概念族：升华概念关打完上报', (tester) async {
    tester.view.physicalSize = const Size(900, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final calls = <int>[];
    final level = parseSublimationLevel(
      File('assets/pep/g8a/data/ch03-sublimation-concept.json')
          .readAsStringSync(),
    );
    await tester.pumpWidget(_scoped(calls, Ch03SublimationPage(level: level)));
    for (final q in level.sorts) {
      for (var pos = 0; pos < q.ring.length; pos++) {
        final labels = [
          for (final t in tester.widgetList<Text>(find.byType(Text)))
            if (q.ring.contains(t.data)) t.data!,
        ];
        if (labels[pos] != q.ring[pos]) {
          await tester.tap(find.text(labels[pos]));
          await tester.pump();
          await tester.tap(find.text(q.ring[pos]));
          await tester.pump();
        }
      }
      await tester.tap(find.text('检查'));
      await tester.pump();
      await tester.tap(find.byKey(const Key('ch3s5-next')));
      await tester.pump();
    }
    await tester.tap(
      find.byKey(Key('ch3s5-option-${level.choice.correctIndex}')),
    );
    await tester.pump();
    await tester.tap(find.byKey(const Key('ch3s5-next')));
    await tester.pump();
    _expectReportedOnce(calls);
  });

  testWidgets('Boss 选择族：第三章 Boss 答完上报', (tester) async {
    tester.view.physicalSize = const Size(800, 3000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final calls = <int>[];
    final d = Ch03BossQuestions.fromBank(
      const QuestionBankLoader().parse(
        File('assets/pep/g8a/data/ch03-boss.json').readAsStringSync(),
      ),
      knowledgeTable,
    );
    await tester.pumpWidget(
      _scoped(
        calls,
        Ch03BossPage(questions: d.formal, reserve: d.reserve, texts: d.texts),
      ),
    );
    for (final q in d.formal) {
      await tester.tap(find.byKey(Key('boss-option-${q.correctIndex}')));
      await tester.pump();
      await tester.tap(find.byKey(const Key('boss-next')));
      await tester.pump();
    }
    _expectReportedOnce(calls);
  });

  testWidgets('t1_param 族：调音台答对后上报', (tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 1400));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final calls = <int>[];
    final src = File('assets/pep/g8a/data/pitch_console.json')
        .readAsStringSync();
    await tester.pumpWidget(
      _scoped(
        calls,
        PitchConsolePage(source: src, sceneId: 'l1', onDone: (_) {}),
      ),
    );
    await tester.drag(
      find.byKey(const Key('pitch-amp')),
      const Offset(2000, 0),
    );
    await tester.pump();
    for (final k in ['pitch-submit', 'pitch-next']) {
      final f = find.byKey(Key(k));
      await tester.ensureVisible(f);
      await tester.tap(f);
      await tester.pump();
    }
    _expectReportedOnce(calls);
  });

  testWidgets('匀速页：答完最后一题点「完成」上报', (tester) async {
    final calls = <int>[];
    await tester.pumpWidget(
      _scoped(
        calls,
        P3UniformPage(
          questions: [p3UniformQuestions.first],
          source: p3PageSource,
        ),
      ),
    );
    for (var i = 1; i < 4; i++) {
      await tester.ensureVisible(find.byKey(Key('p3-seg-$i')));
      await tester.tap(find.byKey(Key('p3-seg-$i')));
      await tester.pump();
    }
    await tester.ensureVisible(find.byKey(const Key('p3-uniform')));
    await tester.tap(find.byKey(const Key('p3-uniform')));
    await tester.pump();
    await tester.ensureVisible(find.text('完成'));
    await tester.tap(find.text('完成'));
    await tester.pump();
    _expectReportedOnce(calls);
  });
}
