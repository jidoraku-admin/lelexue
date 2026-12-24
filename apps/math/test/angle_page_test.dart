// MA-13 B6：角卡拼搭练习页（#3）。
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
      File('assets/pep/g3a/data/math-g3-unit05-build-items.json')
          .readAsStringSync(),
    );
  });

  test('摆法统计与反馈：不含度数，太大/太小/空盘', () {
    final obtuse = items[2];
    expect(angleFeedback(obtuse, {}), contains('先放'));
    expect(angleFeedback(obtuse, {'s0': 'h-0'}), contains('小'));
    expect(angleFeedback(items[0], {'s0': 'r-0'}), contains('大'));
    expect(angleFeedback(obtuse, {'s0': 'r-0', 's1': 'r-1'}), contains('太大'));
  });

  test('拖拽配置：一张直角卡判直角，两张半直角卡判直角', () {
    final c = angleConfigFor(items[1], onAnswer: (_) {});
    expect(c.judge!({'s0': 'r-0'}).correct, isTrue);
    expect(c.judge!({'s0': 'h-0', 's1': 'h-1'}).correct, isTrue);
    expect(c.judge!({'s0': 'h-0'}).correct, isFalse);
  });

  test('扇形角：直角卡 90°、半直角卡 45° 依次相接', () {
    final p = AnglePreviewPainter(1, 2);
    expect(
      p.sweeps.fold<double>(0, (a, b) => a + b),
      closeTo(3.14159265, 1e-6),
    );
    expect(AnglePreviewPainter(0, 0).sweeps, isEmpty);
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
