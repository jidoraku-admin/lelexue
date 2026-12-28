// PH-IN-85 第三批重玩修补：小数取位、最后一题按钮「完成」、统一结算。
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/ch03_boss_page.dart';
import 'package:lelexue_physics/data/ch03_boss_questions.dart';
import 'package:lelexue_physics/data/question_bank.dart';
import 'package:lelexue_physics/p3_uniform_page.dart';
import 'package:lelexue_physics/templates/t1_param/pitch_console_page.dart';
import 'package:lelexue_physics/physics_settlement.dart';
import 'package:material_ui/material_ui.dart';

import 'support/ch01_fixture.dart';
import 'support/knowledge_fixture.dart';

void main() {
  testWidgets('匀速第 3 题：路程差显示 0.8，不出现浮点尾巴', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: P3UniformPage(
          questions: [p3UniformQuestions[2]],
          source: p3PageSource,
        ),
      ),
    );
    for (var i = 1; i < p3UniformQuestions[2].cumulativeM.length; i++) {
      await tester.ensureVisible(find.byKey(Key('p3-seg-$i')));
      await tester.tap(find.byKey(Key('p3-seg-$i')));
      await tester.pump();
    }
    expect(find.textContaining('0.8'), findsWidgets);
    expect(find.textContaining('0.7999'), findsNothing);
  });

  testWidgets('最后一题答完，按钮写「完成」，点后进统一结算', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: P3UniformPage(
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
    expect(find.text('下一题'), findsNothing);
    await tester.ensureVisible(find.text('完成'));
    await tester.tap(find.text('完成'));
    await tester.pump();
    expect(find.byType(PhysicsSettlement), findsOneWidget);
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/ph_in_85_p3_uniform_settlement.png'),
    );
  });

  testWidgets('Boss 答完进统一结算页（golden）', (tester) async {
    tester.view.physicalSize = const Size(800, 3000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final text =
        File('assets/pep/g8a/data/ch03-boss.json').readAsStringSync();
    final d = Ch03BossQuestions.fromBank(
        const QuestionBankLoader().parse(text), knowledgeTable);
    await tester.pumpWidget(
      MaterialApp(
        home: Ch03BossPage(
            questions: d.formal, reserve: d.reserve, texts: d.texts),
      ),
    );
    for (final q in d.formal) {
      await tester.tap(find.byKey(Key('boss-option-${q.correctIndex}')));
      await tester.pump();
      await tester.tap(find.byKey(const Key('boss-next')));
      await tester.pump();
    }
    expect(find.byType(PhysicsSettlement), findsOneWidget);
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/ph_in_85_boss_settlement.png'),
    );
  });

  testWidgets('调音台答对后进统一结算页（golden）', (tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 1400));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final src = File('assets/pep/g8a/data/pitch_console.json')
        .readAsStringSync();
    await tester.pumpWidget(
      MaterialApp(
        home: PitchConsolePage(source: src, sceneId: 'l1', onDone: (_) {}),
      ),
    );
    await tester.drag(find.byKey(const Key('pitch-amp')), const Offset(2000, 0));
    await tester.pump();
    for (final k in ['pitch-submit', 'pitch-next']) {
      final f = find.byKey(Key(k));
      await tester.ensureVisible(f);
      await tester.tap(f);
      await tester.pump();
    }
    expect(find.byType(PhysicsSettlement), findsOneWidget);
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/ph_in_85_pitch_settlement.png'),
    );
  });
}
