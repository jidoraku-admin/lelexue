// MA-111：天平左盘「质量未知」、问句、砝码克数同屏；提示出现后按钮不动（决定 0094：截图 = golden）。
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_math/build/measure_judge.dart';
import 'package:lelexue_math/build/measure_page.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('390×844：出现提示后画面数字齐全、按钮位置不变', (t) async {
    const item = MassItem(
      id: 'g1',
      knowledgePointId: 'math.g3.v1.u03.k008',
      prompt: '称一称这袋盐有多重',
      objectName: '一袋盐',
      objectG: 500,
      weightSteps: [100, 200, 500],
    );
    t.view.physicalSize = const Size(390, 844);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(
      const MaterialApp(
        home: Scaffold(body: MassPracticePage(items: [item], groupSize: 1)),
      ),
    );
    expect(find.byKey(const Key('measure-unknown')), findsOneWidget);
    expect(find.text('问：左盘的一袋盐是多少？'), findsOneWidget);
    for (final g in item.weightSteps) {
      expect(find.text(massLabel(g)), findsWidgets);
    }
    await t.tap(find.byKey(const Key('measure-weight-100')));
    await t.pump();
    final before = t.getTopLeft(find.byKey(const Key('measure-check')));
    await t.tap(find.byKey(const Key('measure-check')));
    await t.pump();
    expect(find.byKey(const Key('measure-feedback')), findsOneWidget);
    expect(t.getTopLeft(find.byKey(const Key('measure-check'))), before);
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/ma111_balance_hint.png'),
    );
  });
}
