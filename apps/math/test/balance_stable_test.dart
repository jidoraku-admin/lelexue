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

  testWidgets('偏重的一边慢慢沉下去，平衡时回正', (t) async {
    const item = MassItem(
      id: 'a',
      knowledgePointId: 'math.g3.v1.u03.k008',
      prompt: '称一称大米',
      objectName: '一袋大米',
      objectG: 500,
      weightSteps: [500, 1000],
    );
    t.view.physicalSize = const Size(390, 844);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(
      const MaterialApp(
        home: Scaffold(body: MassPracticePage(items: [item], groupSize: 1)),
      ),
    );
    double pan() => t.getTopLeft(find.byKey(const Key('measure-pan'))).dy;
    double obj() => t.getTopLeft(find.byKey(const Key('measure-object'))).dy;
    final y0 = pan(); // 空盘：物体重，右盘在上，左盘低
    await t.tap(find.byKey(const Key('measure-weight-1000')));
    await t.pump(); // 动画从这一帧开始
    await t.pump(const Duration(milliseconds: 550)); // 过了回正点、还没到底
    final mid = pan();
    await t.pumpAndSettle();
    final end = pan();
    expect(mid, greaterThan(y0), reason: '砝码重了，右盘开始下沉');
    expect(mid, lessThan(end), reason: '是慢慢沉下去，不是一下到位');
    // 换成平衡：500 克，两边回正。
    await t.tap(find.byKey(const Key('measure-clear')));
    await t.tap(find.byKey(const Key('measure-weight-500')));
    await t.pumpAndSettle();
    expect((pan() - obj()).abs(), lessThan(40), reason: '平衡时两盘回到同一高度附近');
  });
}
