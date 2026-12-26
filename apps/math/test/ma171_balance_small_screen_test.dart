// MA-171：360×640 下加砝码时，天平、右盘与砝码按钮同屏可见。
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_math/build/measure_judge.dart';
import 'package:lelexue_math/build/measure_page.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  const item = MassItem(
    id: 'a',
    knowledgePointId: 'math.g3.v1.u03.k008',
    prompt: '称一称大米',
    objectName: '一袋大米',
    objectG: 500,
    weightSteps: [100, 200, 1000],
  );
  for (final size in [const Size(360, 640), const Size(390, 844)]) {
    testWidgets('${size.width.toInt()}×${size.height.toInt()} 加砝码时天平与右盘同屏', (
      t,
    ) async {
      t.view.physicalSize = size;
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      await t.pumpWidget(
        MaterialApp(
          home: Scaffold(
            appBar: AppBar(title: const Text('称重')),
            body: const MassPracticePage(items: [item], groupSize: 1),
          ),
        ),
      );
      void visible(String k) {
        final r = t.getRect(find.byKey(Key(k)));
        expect(r.top, greaterThanOrEqualTo(0), reason: '$k 顶部出屏');
        expect(r.bottom, lessThanOrEqualTo(size.height), reason: '$k 底部出屏');
      }

      for (final g in [100, 100, 200]) {
        await t.tap(find.byKey(Key('measure-weight-$g')));
        await t.pump(const Duration(milliseconds: 400));
        visible('measure-pan');
        visible('measure-object');
        visible('measure-weight-$g');
        visible('measure-check');
      }
    });
  }
}
