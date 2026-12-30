// 课页情境舞台：u02.l3 的制氧装置由代码画在右侧中下部；两种屏幕各出一张图核对。
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chemistry/slices/learn/lesson_stage.dart';
import 'package:material_ui/material_ui.dart';

const _cases = {
  'u04l2': ('u04.l2', 'electrolysis'),
  'u06l3': ('u06.l3', 'co2Prep'),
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
                  child: ChemLessonStage(lessonId: c.value.$1),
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
              child: ChemLessonStage(lessonId: id),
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
      final ids = kStageScene.keys.toList()..sort();
      final cols = e.value.$1;
      final cellW = e.value.$2 / cols - 8;
      final cellH = e.key == 'wide' ? cellW * 0.42 + 22 : cellW / 1.25 + 22;
      final rows = (ids.length / cols).ceil();
      t.view.physicalSize = Size(e.value.$2, rows * (cellH + 8) + 8);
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
                  for (final id in ids)
                    SizedBox(
                      width: cellW,
                      height: cellH,
                      child: Column(
                        children: [
                          Text(id, style: const TextStyle(fontSize: 12)),
                          Expanded(child: ChemLessonStage(lessonId: id)),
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
