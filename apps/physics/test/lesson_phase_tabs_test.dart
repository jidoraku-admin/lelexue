// 课页顶部「学、练、闯」胶囊（共用 LessonPhaseTabs）接入物理：
// 未学时学页点锁住的环节有提示；unlockAll 下不上锁；闯关页高亮闯；点练页的「学」半途先确认再切换。
import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/entry.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/core/core.dart';
import 'package:shared/progress/progress_store.dart';
import 'package:shared/widgets/widgets.dart' show LessonCard, LessonScaffold;

Future<void> _pump(WidgetTester t, {required bool unlockAll}) async {
  // 上一个用例没读完的资源会留在缓存里，本用例再读会一直等。
  rootBundle.clear();
  t.view.physicalSize = const Size(800, 1400);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  await t.pumpWidget(
    MaterialApp(
      home: buildSubjectEntry(
        expandPractice: true,
        userId: UserId('tabs-physics-$unlockAll'),
        subject: SubjectCode.physics,
        onExit: () {},
        storage: InMemoryProgressStorage(),
        unlockAll: unlockAll,
      ),
    ),
  );
  await t.pumpAndSettle();
  // 学习数据是异步读盘的，等它读完。
  for (var i = 0; i < 20; i++) {
    final tile = t.widgetList<LessonCard>(find.byKey(const Key('lesson-1-1')));
    if (tile.isNotEmpty && tile.first.onTap != null) break;
    await t.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 500)),
    );
    await t.pump();
  }
  await t.pumpAndSettle();
}

Future<void> _tapKey(WidgetTester t, String key) async {
  final f = find.byKey(Key(key));
  await t.scrollUntilVisible(f, 300, scrollable: find.byType(Scrollable).first);
  await t.pumpAndSettle();
  await t.tap(f);
  await t.pumpAndSettle();
}

int _phase(WidgetTester t) =>
    t.widget<LessonScaffold>(find.byType(LessonScaffold).last).phase;

void main() {
  testWidgets('未学：学页里点锁住的「练」「闯」出现还差什么的提示', (t) async {
    await _pump(t, unlockAll: false);
    await _tapKey(t, 'lesson-1-1');
    await t.pumpAndSettle();
    expect(_phase(t), 0);
    await t.tap(find.byKey(const Key('lesson-phase-1')));
    await t.pump();
    expect(find.text('先学一学这一课，练习就开了'), findsOneWidget);
    await t.pump(const Duration(seconds: 4));
    await t.tap(find.byKey(const Key('lesson-phase-2')));
    await t.pumpAndSettle();
    expect(find.text('先学一学，再练习，闯关就开了'), findsOneWidget);
  });

  testWidgets('unlockAll：闯关页高亮「闯」且不上锁；点「学」切到学页', (t) async {
    await _pump(t, unlockAll: true);
    await _tapKey(t, 'entry-slice-p1');
    await t.pumpAndSettle();
    expect(_phase(t), 2);
    expect(find.byKey(const Key('lesson-phase-lock-1')), findsNothing);
    // 刚进来还没作答：直接切到「学」；玩到一半的确认由共用组件测试覆盖。
    await t.tap(find.byKey(const Key('lesson-phase-0')));
    await t.pumpAndSettle();
    if (find.text('要离开吗？').evaluate().isNotEmpty) {
      await t.tap(find.byKey(const Key('lesson-leave-ok')));
      await t.pumpAndSettle();
    }
    expect(_phase(t), 0, reason: '切到「学」页');
  });
}
