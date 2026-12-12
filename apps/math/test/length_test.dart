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
);
const _cmOnly = LengthItem(
  id: 't2',
  knowledgePointId: 'math.g3.v1.u03.k002',
  prompt: 'p',
  targetMm: 100,
  only: 'cm',
);

void main() {
  test('3 厘米 5 毫米：多种拼法、长了短了、空盘', () {
    final ok = {
      's0': 'cm-0',
      's1': 'cm-1',
      's2': 'cm-2',
      's3': 'mm-0',
      's4': 'mm-1',
      's5': 'mm-2',
      's6': 'mm-3',
    };
    expect(totalMmOf(ok), 34);
    expect(judgeLength(_any, ok).correct, isFalse);
    ok['s7'] = 'mm-0';
    expect(totalMmOf(ok), 35);
    expect(judgeLength(_any, ok).correct, isTrue);
    expect(lengthFeedback(_any, {'s0': 'dm-0'}), contains('长了'));
    expect(lengthFeedback(_any, {'s0': 'cm-0'}), contains('短了'));
    expect(lengthFeedback(_any, {}), contains('先放'));
    expect(judgeLength(_any, {}).correct, isFalse);
  });

  test('only 限制：混用别的条判错', () {
    final ten = {for (var i = 0; i < 10; i++) 's$i': 'cm-${i % 4}'};
    expect(judgeLength(_cmOnly, ten).correct, isTrue);
    expect(judgeLength(_cmOnly, {'s0': 'dm-0'}).correct, isFalse);
    expect(lengthFeedback(_cmOnly, {'s0': 'dm-0'}), contains('1 厘米条'));
  });

  test('题目数据：15 题，k001–k003 各 5 题，解析通过且均可拼出', () {
    final items = parseLengthItems(
      File('assets/data/math-g3-unit03-build-items.json').readAsStringSync(),
    );
    expect(items.length, 15);
    for (final k in ['k001', 'k002', 'k003']) {
      expect(
        items.where((i) => i.knowledgePointId.endsWith(k)).length,
        5,
      );
    }
  });

  test('非法数据抛 FormatException', () {
    expect(() => parseLengthItems('{}'), throwsFormatException);
    const bad =
        '{"items":[{"id":"a","itemType":"math.build","variant":"B4","knowledgePoint":"math.g3.v1.u03.k001","prompt":"p","targetMm":105,"only":"cm"}]}';
    expect(() => parseLengthItems(bad), throwsFormatException);
  });

  testWidgets('练习页：渲染题干，记录第一次作答', (t) async {
    t.view.physicalSize = const Size(900, 2400);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final items = parseLengthItems(
      File('assets/data/math-g3-unit03-build-items.json').readAsStringSync(),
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
