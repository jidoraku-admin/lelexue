// MA-103：天平横梁倾斜到最大时，盘子不再压住题干和砝码（决定 0094：截图 = golden）。
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_math/build/measure_judge.dart';
import 'package:lelexue_math/build/measure_page.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('倾斜最大时横梁四角都在题干之下、砝码区之上', (t) async {
    const item = MassItem(
      id: 'g1',
      knowledgePointId: 'math.g3.v1.u03.k008',
      prompt: '称一称这袋大米有多重',
      objectName: '一袋大米',
      objectG: 500,
      weightSteps: [100, 1000],
    );
    t.view.physicalSize = const Size(900, 1400);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(
      const MaterialApp(
        home: Scaffold(body: MassPracticePage(items: [item], groupSize: 1)),
      ),
    );
    // 右盘放 1000 克：差距很大，倾角取上限 0.35 弧度。
    await t.tap(find.byKey(const Key('measure-weight-1000')));
    await t.pump();

    final box = t.renderObject<RenderBox>(
      find.byKey(const Key('measure-beam')),
    );
    final ys = [
      box.localToGlobal(Offset.zero).dy,
      box.localToGlobal(Offset(box.size.width, 0)).dy,
      box.localToGlobal(Offset(0, box.size.height)).dy,
      box.localToGlobal(Offset(box.size.width, box.size.height)).dy,
    ];
    final top = ys.reduce((a, b) => a < b ? a : b);
    final bottom = ys.reduce((a, b) => a > b ? a : b);
    final promptBottom = t
        .getBottomLeft(find.byKey(const Key('measure-prompt')))
        .dy;
    final chipsTop = t
        .getTopLeft(find.byKey(const Key('measure-weight-100')))
        .dy;
    expect(top, greaterThanOrEqualTo(promptBottom), reason: '横梁最高点不得压住题干');
    expect(bottom, lessThanOrEqualTo(chipsTop), reason: '横梁最低点不得压住砝码');

    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/ma103_balance_max_tilt.png'),
    );
  });
}
