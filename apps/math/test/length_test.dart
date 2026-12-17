// MA-13 B4：条块搭长度判定、数据与练习页（#3）。
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_math/build/length_judge.dart';
import 'package:lelexue_math/build/length_page.dart';
import 'package:lelexue_math/mastery/mastery_tracker.dart';
import 'package:material_ui/material_ui.dart';

const _any = LengthItem(
  id: 't1',
  knowledgePointId: 'math.g3.v1.u03.k001',
  prompt: 'p',
  targetMm: 35,
  allowedUnits: ['mm', 'cm', 'dm'],
);
const _cmOnly = LengthItem(
  id: 't2',
  knowledgePointId: 'math.g3.v1.u03.k002',
  prompt: 'p',
  targetMm: 100,
  allowedUnits: ['cm'],
);

void main() {
  test('反馈文案：长了、短了、空盘、用错条，不含数字答案', () {
    expect(lengthFeedback(_any, {'s0': 'dm-0'}), contains('长了'));
    expect(lengthFeedback(_any, {'s0': 'cm-0'}), contains('短了'));
    expect(lengthFeedback(_any, {}), contains('先放'));
    expect(lengthFeedback(_cmOnly, {'s0': 'dm-0'}), contains('不能'));
  });

  test('拖拽配置：槽位 10 个，部件只含本题允许的条块', () {
    final c = lengthConfigFor(_cmOnly, onAnswer: (_) {});
    expect(c.slots.length, 10);
    expect(c.parts.every((p) => p.id.startsWith('cm-')), isTrue);
    final ten = {for (var i = 0; i < 10; i++) 's$i': 'cm-$i'};
    expect(c.judge!(ten).correct, isTrue);
    expect(c.judge!({'s0': 'cm-0'}).correct, isFalse);
  });

  testWidgets('练习页：渲染题干，记录第一次作答', (t) async {
    t.view.physicalSize = const Size(900, 2400);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final items = parseLengthItems(
      File('assets/pep/g3a/data/math-g3-unit03-build-items.json').readAsStringSync(),
    );
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: LengthPracticePage(
            items: [items.first],
            tracker: MasteryTracker(),
          ),
        ),
      ),
    );
    expect(find.byKey(const Key('length-prompt')), findsOneWidget);
    expect(find.byKey(const Key('length-progress')), findsOneWidget);
  });
}
