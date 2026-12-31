import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chinese/ui/lesson_art.dart';

// CH-269：26 课每课都有自己的情景图（960×400 原比例完整显示），不再退回单元图；课号未知才回退。
const _withScene = {
  1,
  2,
  3,
  4,
  5,
  6,
  7,
  8,
  9,
  10,
  11,
  12,
  13,
  14,
  15,
  16,
  17,
  18,
  19,
  20,
  21,
  22,
  23,
  24,
  25,
  26,
};

void main() {
  test('登记课表：26 课每课都有情景图，未知课号没有', () {
    for (var n = 1; n <= 26; n++) {
      expect(lessonSceneArt(n) != null, _withScene.contains(n), reason: '第$n课');
    }
    expect(lessonSceneArt(99), isNull);
  });

  for (final w in [360.0, 1905.0]) {
    testWidgets('宽 $w：26 课都按 2.4:1 完整显示且不溢出', (t) async {
      t.view.physicalSize = Size(w, 800);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      for (final n in _withScene) {
        await t.pumpWidget(
          MaterialApp(
            key: UniqueKey(),
            home: Scaffold(
              body: Center(child: LessonArt(lesson: n)),
            ),
          ),
        );
        final box = t.getSize(find.byKey(const ValueKey('lesson-scene-art')));
        expect(box.width / box.height, closeTo(2.4, 0.01), reason: '第$n课');
        expect(box.width, lessThanOrEqualTo(w));
        expect(t.takeException(), isNull);
      }
    });
  }

  testWidgets('未知课号不出现情景图组件（回退矢量图）', (t) async {
    await t.pumpWidget(
      const MaterialApp(home: Scaffold(body: LessonArt(lesson: 99))),
    );
    expect(find.byKey(const ValueKey('lesson-scene-art')), findsNothing);
  });
}
