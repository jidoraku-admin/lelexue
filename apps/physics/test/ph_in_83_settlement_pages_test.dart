import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/ch03_sublimation_page.dart';
import 'package:lelexue_physics/ch03_sublimation_questions.dart';
import 'package:lelexue_physics/ch03_temperature_page.dart';
import 'package:lelexue_physics/ch05_lens_concept_page.dart';
import 'package:lelexue_physics/data/choice_level.dart';
import 'package:material_ui/material_ui.dart';

import 'support/settlement_expect.dart';

// PH-IN-83：升华、温度、透镜三个玩法走到结算页，能看到乐乐、星级、下一步。
ChoiceLevel _load(String name) => const ChoiceLevelLoader()
    .parseLevel(File('assets/pep/g8a/data/$name.json').readAsStringSync());

void main() {
  testWidgets('温度概念关：答完 5 题到结算页', (tester) async {
    final level = _load('ch03-temperature-concept');
    await tester.pumpWidget(MaterialApp(home: Ch03TemperaturePage(level: level)));
    for (final q in level.questions) {
      await tester.tap(find.byKey(Key('ch3s1-option-${q.correctIndex}')));
      await tester.pump();
      await tester.tap(find.text('下一题'));
      await tester.pump();
    }
    expectSettlementShown();
  });

  testWidgets('透镜概念关：答完 5 题到结算页', (tester) async {
    final level = _load('ch05-lens-concept');
    await tester.pumpWidget(MaterialApp(home: Ch05LensConceptPage(level: level)));
    for (final q in level.questions) {
      await tester.tap(find.byKey(Key('ch5s1-option-${q.correctIndex}')));
      await tester.pump();
      await tester.tap(find.text('下一题'));
      await tester.pump();
    }
    expectSettlementShown();
  });

  testWidgets('升华概念关：4 道排序加 1 道选择，到结算页', (tester) async {
    tester.view.physicalSize = const Size(900, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final level = parseSublimationLevel(
      File('assets/pep/g8a/data/ch03-sublimation-concept.json')
          .readAsStringSync(),
    );
    await tester.pumpWidget(MaterialApp(home: Ch03SublimationPage(level: level)));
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
    await tester.tap(find.byKey(Key('ch3s5-option-${level.choice.correctIndex}')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('ch3s5-next')));
    await tester.pump();
    expectSettlementShown();
  });
}
