import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/ui/learn_figures.dart';

/// 学页代码画的配图：每一张在 360 窄屏和 1905 宽屏都能画出来、不溢出。
void main() {
  const cases = [
    'u1-a#3',
    'u1-b#3',
    'u2-a#5',
    'u2-c#5',
    'u1-c#5',
    'u2-c#6',
    'u5-a#5',
    'u5-c#4',
    'u6-b#7',
    'u6-c#2',
    'u6-c#3',
  ];
  for (final size in const [Size(360, 740), Size(1905, 840)]) {
    for (final c in cases) {
      testWidgets('配图 $c ${size.width.toInt()} 宽', (t) async {
        t.view.physicalSize = size;
        t.view.devicePixelRatio = 1;
        addTearDown(t.view.reset);
        final parts = c.split('#');
        final w = learnFigureFor(parts[0], int.parse(parts[1]));
        expect(w, isNotNull);
        await t.pumpWidget(
          MaterialApp(
            home: Scaffold(body: SingleChildScrollView(child: w!)),
          ),
        );
        await t.pump();
        expect(t.takeException(), isNull);
      });
    }
  }

  test('没有专门配图的屏返回 null', () {
    expect(learnFigureFor('u1-a', 1), isNull);
    expect(learnFigureFor('u9-z', 3), isNull);
  });
}
