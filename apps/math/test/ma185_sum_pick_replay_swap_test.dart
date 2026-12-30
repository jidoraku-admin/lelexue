// MA-185 ⑦：凑数框选「再玩一组」换题，不是同一组重来。
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_math/build/sum_pick_judge.dart';
import 'package:lelexue_math/build/sum_pick_page.dart';
import 'package:lelexue_math/mastery/mastery_tracker.dart';
import 'package:material_ui/material_ui.dart';

const _two = '''
{"groupSize":1,"items":[
{"id":"a1","itemType":"math.build","variant":"sum_pick","knowledgePoint":"math.g3.v1.u02.k001","prompt":"第一关","target":10,"rows":[[4,6]],"needGroups":1,"solution":[[0,0,0,1]],"learned":{"title":"凑十","explain":"4+6=10"}},
{"id":"a2","itemType":"math.build","variant":"sum_pick","knowledgePoint":"math.g3.v1.u02.k001","prompt":"第二关","target":10,"rows":[[3,7]],"needGroups":1,"solution":[[0,0,0,1]],"learned":{"title":"凑十二","explain":"3+7=10"}}
]}
''';

void main() {
  testWidgets('再玩一组换到另一道题', (t) async {
    t.view.physicalSize = const Size(900, 2400);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SumPickPracticePage(
            items: parseSumPickItems(_two),
            tracker: MasteryTracker(),
            playSound: false,
            groupSize: 1,
          ),
        ),
      ),
    );
    expect(find.text('4'), findsOneWidget);
    await t.tap(find.byKey(const Key('sum-pick-cell-0-0')));
    await t.pump();
    await t.tap(find.byKey(const Key('sum-pick-cell-0-1')));
    await t.pump();
    await t.tap(find.byKey(const Key('sum-pick-next')));
    await t.pump();
    await t.tap(find.text('再来一次'));
    await t.pump();
    expect(find.text('3'), findsOneWidget);
    expect(find.text('4'), findsNothing);
  });
}
