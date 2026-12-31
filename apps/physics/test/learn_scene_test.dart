import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/learn/learn_data.dart';
import 'package:lelexue_physics/learn/learn_page.dart';
import 'package:lelexue_physics/learn/learn_scene.dart';
import 'package:lelexue_physics/learn/learn_texts.dart';
import 'package:material_ui/material_ui.dart';

// 学页第 1 屏情景图：文件在、体积小、只挂在第 1 屏、整张显示、不与示意图叠在一起。
void main() {
  final texts = parseLearnTexts(
    File('assets/pep/g8a/learn/ui.json').readAsStringSync(),
  );
  final lessons = <LearnLesson>[
    for (var n = 1; n <= 6; n++)
      ...parseLearnChapter(
        File('assets/pep/g8a/learn/ch0$n.json').readAsStringSync(),
      ),
  ];
  final withScene = [
    for (final l in lessons)
      if (l.screens.first.scene != null) l,
  ];

  testWidgets('有情景图的课：文件存在、不超过 80 KB、已打进资源，且只挂在第 1 屏', (t) async {
    expect(withScene.length, greaterThanOrEqualTo(25));
    for (final l in withScene) {
      final key = l.screens.first.scene!;
      expect(key, l.lessonId);
      final f = File('assets/pep/g8a/learn/scenes/$key.jpg');
      expect(f.existsSync(), isTrue, reason: key);
      expect(f.lengthSync(), lessThanOrEqualTo(80 * 1024), reason: key);
      // 目录式资源不递归：没进 pubspec 的话这里读不到（曾漏过一次）。
      expect(
        (await t.runAsync(
          () => rootBundle.load('assets/pep/g8a/learn/scenes/$key.jpg'),
        ))!.lengthInBytes,
        greaterThan(1000),
        reason: '$key 没打进资源',
      );
      for (var i = 1; i < l.screens.length; i++) {
        expect(l.screens[i].scene, isNull, reason: '$key#${i + 1}');
      }
    }
    final files = Directory('assets/pep/g8a/learn/scenes')
        .listSync()
        .whereType<File>();
    expect(files.length, withScene.length, reason: '图文件和挂图的课一一对应');
  });

  test('树下光斑在树和人的右下方（太阳在左上）', () {
    for (final c in kTreeSpotCenters) {
      expect(c.dx, greaterThan(0.45), reason: '光斑要在树干（约 0.25）和人（约 0.4）右侧');
      expect(c.dy, greaterThan(0.8), reason: '落在地面');
    }
  });

  test('起点线与终点线同样倾斜（斜率 40/126）', () {
    final dx = kStartLineBottom.dx * 960 - kStartLineTop.dx * 960;
    final dy = kStartLineBottom.dy * 400 - kStartLineTop.dy * 400;
    expect(dx / dy, closeTo(40 / 126, 0.005));
  });

  for (final size in const [Size(360, 640), Size(1280, 800)]) {
    testWidgets('第 1 屏显示情景图 ${size.width.toInt()}：整张按 960:400，位于示意图上方', (
      t,
    ) async {
      t.view.physicalSize = size;
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      for (final lesson in withScene) {
        await t.pumpWidget(
          MaterialApp(
            home: LearnLessonPage(
              key: ValueKey('${lesson.lessonId}-${size.width}'),
              title: 't',
              lesson: lesson,
              texts: texts,
              simBuilder: (_) => const SizedBox(),
            ),
          ),
        );
        await t.pump();
        final scene = find.byKey(const ValueKey('learn-scene-0'));
        expect(scene, findsOneWidget, reason: lesson.lessonId);
        final r = t.getRect(
          find.descendant(of: scene, matching: find.byType(AspectRatio)),
        );
        expect(
          r.width / r.height,
          closeTo(kSceneAspect, 0.02),
          reason: lesson.lessonId,
        );
        expect(t.takeException(), isNull, reason: lesson.lessonId);
        final fig = find.byKey(const ValueKey('learn-figure-0'));
        if (fig.evaluate().isNotEmpty) {
          final fr = t.getRect(fig);
          // 宽屏（≥900）左右两栏：示意图在情景图右侧；窄屏：在情景图下方。不叠。
          final wide =
              t.view.physicalSize.width / t.view.devicePixelRatio >= 900;
          if (wide) {
            expect(
              fr.left,
              greaterThanOrEqualTo(r.right - 0.5),
              reason: '宽屏示意图在情景图右侧',
            );
          } else {
            expect(
              fr.top,
              greaterThanOrEqualTo(r.bottom - 0.5),
              reason: '示意图在情景图下方，不叠',
            );
          }
        }
      }
    });
  }
}
