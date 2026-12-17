// MA-13：方块搭建练习页（#3）。
import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:lelexue_math/build/block_scene.dart';
import 'package:lelexue_math/build/build_judge.dart';
import 'package:lelexue_math/build/build_page.dart';
import 'package:lelexue_math/mastery/mastery_tracker.dart';

void main() {
  late List<BuildItem> items;
  setUpAll(() {
    items = parseBuildItems(
      File('assets/pep/g3a/data/math-g3-unit01-build-items.json').readAsStringSync(),
    );
  });

  Future<void> put(WidgetTester t, String part, String slot) async {
    await t.tap(find.byKey(ValueKey('part-$part')));
    await t.pump();
    await t.tap(find.byKey(ValueKey('slot-$slot')));
    await t.pump();
  }

  testWidgets('点选放置：先错后对，只记第一次作答，答错不显示答案', (t) async {
    t.view.physicalSize = const Size(900, 2000);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final tracker = MasteryTracker();
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: BuildPracticePage(items: [items.first], tracker: tracker),
        ),
      ),
    );
    expect(find.byKey(const Key('build-prompt')), findsOneWidget);

    // b001：从上面看 L 形，正面 [1,1,0]。先只放一块，再检查 → 不对。
    await put(t, 'h1-0', 'r2c0');
    await t.tap(find.text('检查'));
    await t.pump();
    expect(find.byKey(const Key('build-feedback')), findsOneWidget);
    expect(find.text('搭对啦！从这里看，和图一模一样。'), findsNothing);
    expect(find.byKey(const Key('build-next')), findsNothing);

    await put(t, 'h1-1', 'r1c0');
    await put(t, 'h1-2', 'r2c1');
    await t.tap(find.text('检查'));
    await t.pump();
    expect(find.text('搭对啦！从这里看，和图一模一样。'), findsOneWidget);
    expect(find.byKey(const Key('build-next')), findsOneWidget);
    // 第一次作答错，重试答对不改记录。
    expect(tracker.attemptsOf('math.g3.v1.u01.k001'), 1);
    expect(tracker.correctOf('math.g3.v1.u01.k001'), 0);

    await t.tap(find.byKey(const Key('build-next')));
    await t.pump();
    expect(find.byKey(const Key('build-summary')), findsOneWidget);
    expect(find.byKey(const Key('build-rule')), findsOneWidget);
    expect(find.textContaining('你刚才用到的道理'), findsOneWidget);
  });

  testWidgets('放积木后立体图跟着变', (t) async {
    t.view.physicalSize = const Size(900, 2000);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(body: BuildPracticePage(items: [items.first])),
      ),
    );
    BlockScene scene() =>
        t.widget<BlockScene>(find.byKey(const Key('build-scene')));
    expect(scene().paintOrder, isEmpty);
    await put(t, 'h2-0', 'r2c0');
    await t.pump();
    expect(scene().paintOrder, [
      const BlockPos(2, 0, 1),
      const BlockPos(2, 0, 2),
    ]);
  });
}
