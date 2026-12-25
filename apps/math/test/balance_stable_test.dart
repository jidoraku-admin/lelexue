// 天平：加砝码、倾斜变化时「称好了」位置不动；盘里砝码很多也不挤出横梁区。
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_math/build/measure_judge.dart';
import 'package:lelexue_math/build/measure_page.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('每加一块砝码「称好了」位置不变，平衡时不提前给答案', (t) async {
    const item = MassItem(
      id: 'a',
      knowledgePointId: 'math.g3.v1.u03.k008',
      prompt: '称一称大米',
      objectName: '一袋大米',
      objectG: 500,
      weightSteps: [100, 200, 1000],
    );
    t.view.physicalSize = const Size(390, 844);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(
      const MaterialApp(
        home: Scaffold(body: MassPracticePage(items: [item], groupSize: 1)),
      ),
    );
    final check = find.byKey(const Key('measure-check'));
    final y0 = t.getTopLeft(check).dy;
    for (final g in [1000, 100, 100, 100, 100, 100, 100, 100, 100]) {
      await t.tap(find.byKey(Key('measure-weight-$g')));
      await t.pump(const Duration(milliseconds: 400));
      expect(t.getTopLeft(check).dy, y0, reason: '加 $g 克后按钮位置变了');
    }
    expect(find.byKey(const Key('measure-balanced-mass')), findsNothing);
  });
}
