// MA-110：天平质量信息可推出、盘上字不旋转。
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_math/build/measure_judge.dart';
import 'package:lelexue_math/build/measure_page.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  const items = [
    MassItem(
      id: 'a',
      knowledgePointId: 'math.g3.v1.u03.k008',
      prompt: '称一称大米',
      objectName: '一袋大米',
      objectG: 500,
      weightSteps: [100, 200, 500],
    ),
    MassItem(
      id: 'b',
      knowledgePointId: 'math.g3.v1.u03.k008',
      prompt: '称一称苹果',
      objectName: '一个苹果',
      objectG: 300,
      weightSteps: [100, 200],
    ),
  ];

  testWidgets('每题：右盘合计 + 平衡 = 可推出左盘质量；盘上字不旋转', (t) async {
    t.view.physicalSize = const Size(900, 1400);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(
      const MaterialApp(
        home: Scaffold(body: MassPracticePage(items: items, groupSize: 2)),
      ),
    );
    for (final item in items) {
      expect(find.byKey(const Key('measure-rule')), findsOneWidget);
      expect(
        find.descendant(
          of: find.byKey(const Key('measure-beam')),
          matching: find.byType(Transform),
        ),
        findsNothing,
      );
      var sum = 0;
      for (final g in item.weightSteps.reversed) {
        while (sum + g <= item.objectG) {
          await t.tap(find.byKey(Key('measure-weight-$g')));
          await t.pump();
          sum += g;
        }
      }
      expect(sum, item.objectG);
      expect(find.text('右盘合计：${massLabel(sum)}'), findsOneWidget);
      // 按「称好了」之前不提前写出物体质量。
      expect(find.byKey(const Key('measure-balanced-mass')), findsNothing);
      await t.tap(find.byKey(const Key('measure-check')));
      await t.pump();
      expect(find.byKey(const Key('measure-balanced-mass')), findsOneWidget);
      await t.tap(find.byKey(const Key('measure-next')));
      await t.pump();
    }
  });
}
