// MA-106：凑数框选结算页「再玩一组」——点击后回到第 1 关，且重玩不再上报掌握度。
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_math/build/sum_pick_judge.dart';
import 'package:lelexue_math/build/sum_pick_page.dart';
import 'package:lelexue_math/mastery/mastery_tracker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart';

const _one = '''
{"groupSize":1,"items":[
{"id":"a1","itemType":"math.build","variant":"sum_pick","knowledgePoint":"math.g3.v1.u02.k001","prompt":"第一关","target":10,"rows":[[4,6]],"needGroups":1,"solution":[[0,0,0,1]],"learned":{"title":"凑十","explain":"4+6=10"}}
]}
''';

Future<void> _solve(WidgetTester t) async {
  await t.tap(find.byKey(const Key('sum-pick-cell-0-0')));
  await t.pump();
  await t.tap(find.byKey(const Key('sum-pick-cell-0-1')));
  await t.pump();
  await t.tap(find.byKey(const Key('sum-pick-next')));
  await t.pump();
}

void main() {
  testWidgets('凑数框选：过关见乐乐、星级，点再玩一组回第 1 关，重玩不再上报掌握度', (t) async {
    t.view.physicalSize = const Size(900, 2400);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    var reports = 0;
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SumPickPracticePage(
            items: parseSumPickItems(_one),
            tracker: MasteryTracker(),
            playSound: false,
            onMasteryDrafts: (_) => reports++,
          ),
        ),
      ),
    );
    await _solve(t);
    expect(find.byType(Mascot), findsOneWidget);
    expect(find.byType(LxStars), findsOneWidget);
    expect(find.text('再玩一组'), findsOneWidget);
    final firstRun = reports;
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/ma106_sum_pick_settlement.png'),
    );

    await t.tap(find.text('再玩一组'));
    await t.pump();
    expect(find.byKey(const Key('sum-pick-prompt')), findsOneWidget);
    expect(find.byKey(const Key('sum-pick-progress')), findsOneWidget);

    await _solve(t);
    expect(find.text('再玩一组'), findsOneWidget);
    expect(reports, firstRun, reason: '重玩不再上报掌握度');
  });
}
