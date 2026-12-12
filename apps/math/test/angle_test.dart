// MA-13 B6：角卡拼搭配置与练习页（#3）。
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

  test('拖拽配置：直角卡 2 张半直角卡 0 张判直角，1 张半直角卡判锐角', () {
    final right = items.firstWhere((i) => i.target == AngleTarget.right);
    final c = angleConfigFor(right, onAnswer: (_) {});
    expect(c.judge!({'s0': 'r-0'}).correct, isTrue);
    expect(c.judge!({'s0': 'h-0', 's1': 'h-1'}).correct, isTrue);
    expect(c.judge!({'s0': 'h-0'}).correct, isFalse);
    expect(c.judge!({}).correct, isFalse);
  });

  test('反馈文案：空盘、过大、偏小，不含度数', () {
    final obtuse = items.firstWhere((i) => i.target == AngleTarget.obtuse);
    expect(angleFeedback(obtuse, {}), contains('先放'));
    expect(angleFeedback(obtuse, {'s0': 'h-0'}), contains('不够大'));
    expect(
      angleFeedback(obtuse, {'s0': 'r-0', 's1': 'r-1', 's2': 'r-2'}),
      contains('太大'),
    );
  });

  testWidgets('练习页：渲染题干与进度', (t) async {
    t.view.physicalSize = const Size(900, 2400);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: AnglePracticePage(items: [items.first], tracker: MasteryTracker()),
        ),
      ),
    );
    expect(find.byKey(const Key('angle-prompt')), findsOneWidget);
    expect(find.byKey(const Key('angle-progress')), findsOneWidget);
  });
}
