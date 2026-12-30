// 课页情境舞台：u02.l3 的制氧装置由代码画在右侧中下部；两种屏幕各出一张图核对。
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chemistry/slices/learn/lesson_stage.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  for (final e in {
    'wide': const Size(1000, 460),
    'phone': const Size(360, 200),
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
