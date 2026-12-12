// MA-13 B3：找出被挡住的方块练习页（#3）。
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:lelexue_math/build/occlusion_judge.dart';
import 'package:lelexue_math/build/occlusion_page.dart';
import 'package:lelexue_math/mastery/mastery_tracker.dart';

void main() {
  late List<OcclusionItem> items;
  setUpAll(() {
    items = parseOcclusionItems(
      File('assets/data/math-g3-unit01-occlusion-items.json')
          .readAsStringSync(),
    );
  });

  Future<void> mark(WidgetTester t, String id) async {
    await t.tap(find.byKey(ValueKey('occ-$id')));
    await t.pump();
  }

  testWidgets('先标错再标对：只记第一次，不显示答案', (t) async {
    t.view.physicalSize = const Size(900, 2000);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final tracker = MasteryTracker();
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: OcclusionPracticePage(items: [items.first], tracker: tracker),
        ),
      ),
    );
    // b013：heights [[0,1,0],[0,0,0],[0,2,0]]，被挡住的是 r0c1l1。
    await mark(t, occlusionCellId(2, 1, 2));
    await t.tap(find.byKey(const Key('occ-check')));
    await t.pump();
    expect(find.textContaining('红色'), findsOneWidget);
    expect(find.byKey(const Key('occ-next')), findsNothing);

    await mark(t, occlusionCellId(2, 1, 2)); // 取消
    await mark(t, occlusionCellId(0, 1, 1));
    await t.tap(find.byKey(const Key('occ-check')));
    await t.pump();
    expect(find.textContaining('找对啦'), findsOneWidget);
    expect(tracker.attemptsOf('math.g3.v1.u01.k005'), 1);
    expect(tracker.correctOf('math.g3.v1.u01.k005'), 0);

    await t.tap(find.byKey(const Key('occ-next')));
    await t.pump();
    expect(find.byKey(const Key('occ-summary')), findsOneWidget);
  });
}
