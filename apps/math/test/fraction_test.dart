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
      File('assets/pep/g3a/data/math-g3-unit06-build-items.json')
          .readAsStringSync(),
    );
  });

  test('3/4：摆 3 块对，少、多、空盘、超过总份数判错', () {
    final it = items[1];
    expect(judgeFraction(it, 3).correct, isTrue);
    expect(judgeFraction(it, 2).correct, isFalse);
    expect(judgeFraction(it, 4).correct, isFalse);
    expect(judgeFraction(it, 0).correct, isFalse);
    expect(judgeFraction(it, 5).correct, isFalse);
  });

  test('反馈文案：少了、多了、空盘，不含数字答案', () {
    final it = items[1];
    expect(fractionFeedback(it, {}), contains('先放'));
    expect(fractionFeedback(it, {'s0': 'f-0'}), contains('少'));
    expect(
      fractionFeedback(it, {
        's0': 'f-0',
        's1': 'f-1',
        's2': 'f-2',
        's3': 'f-3',
      }),
      contains('多'),
    );
  });

  test('拖拽配置：槽位与部件数等于分母，摆满正确份数判对', () {
    final it = items[1];
    final c = fractionConfigFor(it, onAnswer: (_) {});
    expect(c.slots.length, 4);
    expect(c.parts.length, 4);
    expect(c.judge!({'s0': 'f-0', 's1': 'f-1', 's2': 'f-2'}).correct, isTrue);
    expect(c.judge!({'s0': 'f-0'}).correct, isFalse);
  });

  testWidgets('练习页：渲染题干与进度', (t) async {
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
    expect(find.byKey(const Key('fraction-pie')), findsOneWidget);
  });

  test('圆饼按分母分格、摆几块涂几块', () {
    expect(
      FractionPiePainter(4, 2).shouldRepaint(FractionPiePainter(4, 3)),
      isTrue,
    );
    expect(
      FractionPiePainter(4, 2).shouldRepaint(FractionPiePainter(4, 2)),
      isFalse,
    );
  });
}
