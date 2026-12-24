// MA-106：角卡结算页「再玩一组」——点击后回到第 1 关，且重玩不再上报掌握度。
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_math/build/angle_judge.dart';
import 'package:lelexue_math/build/angle_page.dart';
import 'package:lelexue_math/mastery/mastery_tracker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart';

Future<void> _solve(WidgetTester t) async {
  final engine = t.widget<DragBuildView>(find.byType(DragBuildView)).engine;
  expect(engine.place('s0', 'r-0'), isTrue); // 一张直角卡 = 直角
  engine.submit();
  await t.pump();
  await t.tap(find.byKey(const Key('angle-next')));
  await t.pump();
}

void main() {
  testWidgets('角卡：过关见结算页，点再玩一组回第 1 关，重玩不再上报掌握度', (t) async {
    t.view.physicalSize = const Size(900, 2400);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final all = parseAngleItems(
      File('assets/pep/g3a/data/math-g3-unit05-build-items.json')
          .readAsStringSync(),
    );
    final item = all[1]; // 「搭出一个直角」
    var reports = 0;
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: AnglePracticePage(
            items: [item],
            tracker: MasteryTracker(),
            onMasteryDrafts: (_) => reports++,
          ),
        ),
      ),
    );
    await _solve(t);
    expect(find.text('再玩一组'), findsOneWidget);
    final firstRun = reports;
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/ma106_angle_settlement.png'),
    );

    await t.tap(find.text('再玩一组'));
    await t.pump();
    expect(find.byKey(const Key('angle-prompt')), findsOneWidget);
    expect(find.byKey(const Key('angle-progress')), findsOneWidget);

    await _solve(t);
    expect(find.text('再玩一组'), findsOneWidget);
    expect(reports, firstRun, reason: '重玩不再上报掌握度');
  });
}
