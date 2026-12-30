// 课页情境舞台：u02.l3 的制氧装置由代码画在右侧中下部；两种屏幕各出一张图核对。
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chemistry/slices/learn/lesson_stage.dart';
import 'package:material_ui/material_ui.dart';

const _cases = {
  'u04l2': ('u04.l2', 'electrolysis'),
  'u06l3': ('u06.l3', 'co2Prep'),
  'u06a3': ('u06.a3', 'co2Prep'),
  'u02a1': ('u02.a1', 'heatSolidWaterCollect'),
  'u07a4': ('u07.a4', 'burnBlocks'),
  'u07l1': ('u07.l1', 'burnCopper'),
  'u03l1': ('u03.l1', 'microHcl'),
  'u03l2': ('u03.l2', 'microCarbon'),
  'u03l3': ('u03.l3', 'microElements'),
  'u03x2': ('u03.x2', 'microModels'),
};

void main() {
  _oldMain();
  for (final c in _cases.entries) {
    for (final e in {
      'wide': const Size(1000, 460),
      'phone': const Size(360, 320),
    }.entries) {
      testWidgets('${c.value.$1} 舞台装置 · ${e.key}', (t) async {
        t.view.physicalSize = e.value;
        t.view.devicePixelRatio = 1;
        addTearDown(t.view.reset);
        await t.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: RepaintBoundary(
                key: const Key('shot'),
                child: Padding(
                  padding: const EdgeInsets.all(8),
                  child: ChemLessonStage(
                    lessonId: c.value.$1,
                    mode: kStageDiagramScreen.contains(c.value.$1)
                        ? StageMode.diagram
                        : StageMode.full,
                  ),
                ),
              ),
            ),
          ),
        );
        // 情景图异步解码：给真实时间再刷新一帧
        await t.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 400)),
        );
        await t.pump();
        expect(
          find.byKey(Key('chem-stage-apparatus-${c.value.$2}')),
          findsOneWidget,
        );
        await expectLater(
          find.byKey(const Key('shot')),
          matchesGoldenFile('goldens/lesson_stage_${c.key}_${e.key}.png'),
        );
      });
    }
  }
  testWidgets('微观图带图例（颜色是什么、注明示意图），装置图没有图例', (t) async {
    for (final id in ['u03.l1', 'u03.l2', 'u02.l3']) {
      await t.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SizedBox(
              width: 1000,
              height: 460,
              child: ChemLessonStage(
                lessonId: id,
                mode: id == 'u02.l3' ? StageMode.full : StageMode.diagram,
              ),
            ),
          ),
        ),
      );
      expect(
        find.byKey(const Key('chem-stage-legend')),
        id == 'u02.l3' ? findsNothing : findsOneWidget,
        reason: id,
      );
      if (id != 'u02.l3') {
        expect(find.textContaining('示意图'), findsOneWidget);
      }
    }
    await t.pumpWidget(const SizedBox());
    expect(find.text('氢原子'), findsNothing);
  });
  testWidgets('活动课与对应课题共用同一套装置', (t) async {
    expect(kStageApparatus['u02.a1'], kStageApparatus['u02.l3']);
    expect(kStageApparatus['u04.a2'], kStageApparatus['u04.l2']);
    expect(kStageApparatus['u06.a3'], kStageApparatus['u06.l3']);
  });
}

void _oldMain() {
  for (final e in {
    'wide': const Size(1000, 460),
    'phone': const Size(360, 320),
  }.entries) {
    testWidgets('u02.l3 舞台装置 · ${e.key}', (t) async {
      t.view.physicalSize = e.value;
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      await t.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: RepaintBoundary(
              key: const Key('shot'),
              child: Padding(
                padding: const EdgeInsets.all(8),
                child: const ChemLessonStage(lessonId: 'u02.l3'),
              ),
            ),
          ),
        ),
      );
      // 情景图异步解码：给真实时间再刷新一帧
      await t.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 400)),
      );
      await t.pump();
      expect(
        find.byKey(const Key('chem-stage-apparatus-heatSolidWaterCollect')),
        findsOneWidget,
      );
      await expectLater(
        find.byKey(const Key('shot')),
        matchesGoldenFile('goldens/lesson_stage_u02l3_${e.key}.png'),
      );
    });
  }
  testWidgets('手机版背景取景从场景图 40% 以右开始，宽屏不裁', (t) async {
    expect(kPhoneSceneCropLeft, 0.40);
    Future<void> pump(Size size) async {
      t.view.physicalSize = size;
      t.view.devicePixelRatio = 1;
      await t.pumpWidget(
        const MaterialApp(
          home: Scaffold(body: ChemLessonStage(lessonId: 'u02.a1')),
        ),
      );
    }

    await pump(const Size(360, 320));
    expect(find.byKey(const Key('chem-stage-scene-phone')), findsOneWidget);
    final align = t.widget<Align>(
      find
          .descendant(
            of: find.byKey(const Key('chem-stage-scene-phone')),
            matching: find.byType(Align),
          )
          .first,
    );
    expect(align.alignment, Alignment.centerRight);
    expect(align.widthFactor, closeTo(0.60, 1e-9));
    await pump(const Size(1000, 460));
    expect(find.byKey(const Key('chem-stage-scene-phone')), findsNothing);
    addTearDown(t.view.reset);
  });
  for (final e in {'wide': (2, 1400.0), 'phone': (4, 1500.0)}.entries) {
    testWidgets('全部场景图总览 · ${e.key}（人工核对用）', (t) async {
      final narrow = e.key == 'phone';
      // 每课一格；示意图单独占一屏的课拆成「情景」「示意图」两格
      final cells = <(String, StageMode)>[];
      for (final id in kStageScene.keys.toList()..sort()) {
        if (kStageDiagramScreen.contains(id)) {
          cells.add((id, StageMode.scene));
          cells.add((id, StageMode.diagram));
        } else {
          cells.add((id, StageMode.full));
        }
      }
      for (final id in kStageApparatus.keys) {
        if (!kStageScene.containsKey(id)) cells.add((id, StageMode.full));
      }
      final cols = e.value.$1;
      final cellW = e.value.$2 / cols - 8;
      double ratioOf((String, StageMode) c) {
        final hasApp =
            kStageApparatus.containsKey(c.$1) && c.$2 != StageMode.scene;
        if (c.$2 == StageMode.diagram) return narrow ? 1.5 : 2.0;
        if (narrow && hasApp) return 1.25;
        return kStageW / kStageH;
      }

      final heights = [for (final c in cells) cellW / ratioOf(c) + 22];
      var total = 8.0;
      for (var i = 0; i < cells.length; i += cols) {
        total += heights.skip(i).take(cols).reduce((a, b) => a > b ? a : b) + 8;
      }
      t.view.physicalSize = Size(e.value.$2, total);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      await t.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: RepaintBoundary(
              key: const Key('shot'),
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (var i = 0; i < cells.length; i++)
                    SizedBox(
                      width: cellW,
                      height: heights[i],
                      child: Column(
                        children: [
                          Text(
                            '${cells[i].$1} ${cells[i].$2.name}',
                            style: const TextStyle(fontSize: 12),
                          ),
                          Expanded(
                            child: ChemLessonStage(
                              lessonId: cells[i].$1,
                              mode: cells[i].$2,
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      );
      await t.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 800)),
      );
      await t.pump();
      await expectLater(
        find.byKey(const Key('shot')),
        matchesGoldenFile('goldens/lesson_stage_overview_${e.key}.png'),
      );
    });
  }
  testWidgets('不叠装置的课：手机整张情景图按原比例显示，不裁', (t) async {
    t.view.physicalSize = const Size(360, 320);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    for (final id in ['u01.l1', 'u02.l2']) {
      await t.pumpWidget(
        MaterialApp(
          home: Scaffold(body: ChemLessonStage(lessonId: id)),
        ),
      );
      expect(find.byKey(const Key('chem-stage-scene-phone')), findsNothing);
      final size = t.getSize(find.byKey(const Key('chem-stage-box')));
      expect(size.width / size.height, closeTo(kStageW / kStageH, 0.01));
    }
  });
  testWidgets('示意图单独一屏：渐变底不放情景图；情景屏不放示意图', (t) async {
    for (final id in kStageDiagramScreen) {
      await t.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ChemLessonStage(lessonId: id, mode: StageMode.diagram),
          ),
        ),
      );
      expect(find.byType(Image), findsNothing, reason: id);
      expect(
        find.byWidgetPredicate(
          (w) => w.key.toString().contains('chem-stage-apparatus-'),
        ),
        findsOneWidget,
        reason: id,
      );
      await t.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ChemLessonStage(lessonId: id, mode: StageMode.scene),
          ),
        ),
      );
      expect(
        find.byWidgetPredicate(
          (w) => w.key.toString().contains('chem-stage-apparatus-'),
        ),
        findsNothing,
        reason: id,
      );
    }
  });
  testWidgets('登记了场景图的课：文件都在、每张不超过 80 KB', (t) async {
    for (final e in kStageScene.entries) {
      final f = File('assets/rj/g9a/images/stage/${e.value.file}');
      expect(f.existsSync(), isTrue, reason: e.key);
      expect(f.lengthSync() <= 80 * 1024, isTrue, reason: e.key);
    }
  });
  testWidgets('没有登记装置的课只出背景', (t) async {
    await t.pumpWidget(
      const MaterialApp(
        home: Scaffold(body: ChemLessonStage(lessonId: 'u01.l1')),
      ),
    );
    expect(find.byKey(const Key('chem-stage-box')), findsOneWidget);
    expect(find.byType(CustomPaint), findsWidgets);
    expect(
      find.byKey(const Key('chem-stage-apparatus-heatSolidWaterCollect')),
      findsNothing,
    );
  });
}
