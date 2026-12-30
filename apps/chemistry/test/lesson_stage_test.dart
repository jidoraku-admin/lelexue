// 课页情境舞台：u02.l3 的制氧装置由代码画在右侧中下部；两种屏幕各出一张图核对。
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
