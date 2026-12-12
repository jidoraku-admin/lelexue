// MA-13 B5：分块拼分数判定、数据与练习页（#3）。
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_math/build/fraction_judge.dart';
import 'package:lelexue_math/build/fraction_page.dart';
import 'package:lelexue_math/mastery/mastery_tracker.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  late List<FractionItem> items;
  setUpAll(() {
    items = parseFractionItems(
      File('assets/data/math-g3-unit06-build-items.json').readAsStringSync(),
    );
  });

  test('数据：15 题，id 不重复，每个知识点 5 题，份数 2–8', () {
    expect(items.length, 15);
    expect(items.map((i) => i.id).toSet().length, 15);
    for (final kp in ['k001', 'k003', 'k004']) {
      expect(items.where((i) => i.knowledgePointId.endsWith(kp)).length, 5);
    }
    expect(
      items.every((i) => i.denominator >= 2 && i.denominator <= 8),
      isTrue,
    );
  });

  test('精确题：3/4 只认 3 份', () {
    final it = items[5];
    expect(judgeFraction(it, 3).correct, isTrue);
    expect(judgeFraction(it, 2).correct, isFalse);
    expect(judgeFraction(it, 4).correct, isFalse);
    expect(judgeFraction(it, 0).correct, isFalse);
  });

  test('区间题：比 1/2 大但不满，多种份数都对', () {
    final it = items[12];
    expect(judgeFraction(it, 5).correct, isTrue);
    expect(judgeFraction(it, 7).correct, isTrue);
    expect(judgeFraction(it, 4).correct, isFalse);
    expect(judgeFraction(it, 8).correct, isFalse);
  });

  test('非法数据抛 FormatException', () {
    expect(
      () => parseFractionItems(
        '{"items":[{"id":"a","itemType":"math.build","variant":"B5","knowledgePoint":"math.g3.v1.u06.k001","prompt":"p","denominator":9,"minCount":1,"maxCount":1}]}',
      ),
      throwsFormatException,
    );
  });

  test('拖拽配置：槽位数等于分母，反馈不含数字答案', () {
    final it = items[5];
    final c = fractionConfigFor(it, onAnswer: (_) {});
    expect(c.slots.length, 4);
    expect(fractionFeedback(it, {}), contains('先放'));
    expect(fractionFeedback(it, {'s0': 'piece-0'}), contains('少'));
    expect(
      fractionFeedback(it, {
        's0': 'piece-0',
        's1': 'piece-1',
        's2': 'piece-2',
        's3': 'piece-3',
      }),
      contains('多'),
    );
  });

  testWidgets('练习页：渲染题干，进度可见', (t) async {
    t.view.physicalSize = const Size(900, 2400);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: FractionPracticePage(
            items: [items.first],
            tracker: MasteryTracker(),
          ),
        ),
      ),
    );
    expect(find.byKey(const Key('fraction-prompt')), findsOneWidget);
    expect(find.byKey(const Key('fraction-progress')), findsOneWidget);
  });
}
