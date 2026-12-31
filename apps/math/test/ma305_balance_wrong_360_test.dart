// MA-305：360×640 天平答错后，「回去看讲解」要能滚到固定栏上方并点得动（不被「称好了」栏压住）。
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
    weightSteps: [100, 200, 500, 1000],
    hint: '先放大的，再用小的补到平衡',
  );
  for (final size in [const Size(360, 640), const Size(390, 844)]) {
    testWidgets('${size.width.toInt()}×${size.height.toInt()} 答错：回去看讲解在固定栏上方且点得动', (
      t,
    ) async {
      t.view.physicalSize = size;
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      var back = 0;
      await t.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: MassPracticePage(
              items: const [item],
              groupSize: 1,
              onBackToLearn: () => back++,
            ),
          ),
        ),
      );
      await t.tap(find.byKey(const Key('measure-weight-1000')));
      await t.pump(const Duration(milliseconds: 400));
      await t.tap(find.byKey(const Key('measure-check')));
      await t.pump(const Duration(milliseconds: 400));
      await t.ensureVisible(find.byKey(const Key('measure-learn')));
      await t.pump(const Duration(milliseconds: 400));
      final learn = t.getRect(find.byKey(const Key('measure-learn')));
      final bar = t.getRect(find.byKey(const Key('measure-check')));
      expect(learn.bottom, lessThanOrEqualTo(bar.top), reason: '被固定栏压住');
      await t.tap(find.byKey(const Key('measure-learn')));
      expect(back, 1);
    });
  }
}
