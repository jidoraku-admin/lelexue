// MA-306：闯关地图里做完一关，结算页点「回到课」要回到地图并记这一关已通过，
// 不能停在「开始这一关」介绍页、地图仍写「去闯关」。
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_math/build/math_settlement.dart';
import 'package:lelexue_math/mastery/mastery_tracker.dart';
import 'package:lelexue_math/units/final_map.dart';
import 'package:material_ui/material_ui.dart';

const _stages = [
  MapStage(
    id: 'a',
    sourcePage: PlayKind.choice,
    knowledgePointId: 'math.g3.v1.u04.k012',
    itemFrom: 0,
    itemTo: 0,
  ),
  MapStage(
    id: 'b',
    sourcePage: PlayKind.choice,
    knowledgePointId: 'math.g3.v1.u04.k012',
    itemFrom: 0,
    itemTo: 0,
  ),
];

Widget _map() => MaterialApp(
  home: FinalMapPage(
    stages: _stages,
    stageTitle: (s) => s.id == 'a' ? '第一关' : '第二关',
    doneText: '都通过啦',
    stageBuilder: (ctx, stage, onDone) => Scaffold(
      body: TextButton(
        key: Key('intro-${stage.id}'),
        // 与课页一致：介绍页点开始，再开玩法页；玩法页结算的「下一步」交回地图。
        onPressed: () => Navigator.of(ctx).push(
          MaterialPageRoute<void>(
            builder: (pc) {
              final tr = MasteryTracker()..record('math.g3.v1.u04.k012', true);
              return Scaffold(
                body: MathStepFlow(
                  isLast: false,
                  
                  leaveIsNext: true,
                  onNext: () {
                    Navigator.of(pc).pop();
                    onDone(true);
                  },
                  child: mathSettlement(
                    prefix: 'g',
                    tracker: tr,
                    onBack: () => Navigator.of(pc).maybePop(),
                  ),
                ),
              );
            },
          ),
        ),
        child: const Text('开始这一关'),
      ),
    ),
  ),
);

void main() {
  for (final size in const [Size(360, 640), Size(1905, 840)]) {
    testWidgets('${size.width.toInt()} 宽：结算「回到课」回地图，该关已通过，下一关可点', (t) async {
      t.view.physicalSize = size;
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      await t.pumpWidget(_map());
      await t.tap(find.text('去闯关').first);
      await t.pumpAndSettle();
      await t.tap(find.text('开始这一关'));
      await t.pumpAndSettle();
      final back = find.text('回到课');
      expect(back, findsOneWidget);
      await t.ensureVisible(back);
      await t.tap(back);
      await t.pumpAndSettle();
      expect(find.text('开始这一关'), findsNothing, reason: '不能停在介绍页');
      expect(find.text('已通过 1 关，共 2 关'), findsOneWidget);
      expect(find.text('去闯关'), findsOneWidget, reason: '第二关还没闯');
      expect(find.text('再玩一次'), findsOneWidget);
    });
  }
}
