// MA-13 B6：角卡拼搭练习页与拖拽配置（#3）。
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_math/build/angle_judge.dart';
import 'package:lelexue_math/build/angle_page.dart';
import 'package:lelexue_math/mastery/mastery_tracker.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  late List<AngleItem> items;
  setUpAll(() {
    items = parseAngleItems(
      File('assets/data/math-g3-unit05-build-items.json').readAsStringSync(),
    );
  });

  test('拖拽配置：2 张半直角卡拼成直角判对，1 张判锐角', () {
    final it = items[1]; // 直角
    final c = angleConfigFor(it, onAnswer: (_) {});
    expect(c.slots.length, 4);
    expect(c.parts.length, 6);
    expect(c.judge!({'s0': 'h-0', 's1': 'h-1'}).correct, isTrue);
    expect(c.judge!({'s0': 'r-0'}).correct, isTrue);
    expect(c.judge!({'s0': 'h-0'}).correct, isFalse);
  });

  test('反馈文案：空盘、锐角、钝角、过大', () {
    final it = items[1];
    expect(angleFeedback(it, {}), contains('先放'));
    expect(angleFeedback(it, {'s0': 'h-0'}), contains('锐角'));
    expect(angleFeedback(it, {'s0': 'r-0', 's1': 'h-0'}), contains('钝角'));
    expect(angleFeedback(it, {'s0': 'r-0', 's1': 'r-1'}), contains('太大'));
  });

  testWidgets('练习页：渲染题干与进度', (t) async {
    t.view.physicalSize = const Size(900, 2400);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: AnglePracticePage(
            items: [items.first],
            tracker: MasteryTracker(),
          ),
        ),
      ),
    );
    expect(find.byKey(const Key('angle-prompt')), findsOneWidget);
    expect(find.byKey(const Key('angle-progress')), findsOneWidget);
  });
}
