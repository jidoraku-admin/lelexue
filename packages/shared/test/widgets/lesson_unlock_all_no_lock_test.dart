// 测试站（LELEXUE_UNLOCK_ALL=true）：课页顶部学练闯胶囊、课页胶囊条全程不显示锁。
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/progress/lesson_lamps.dart';
import 'package:shared/widgets/widgets.dart';

LessonLampState _s({bool l = false, bool p = false, bool d = false}) =>
    judgeLessonLamps(LessonLampFacts(learned: l, practiced: p, dared: d));

Widget _wrap(Widget child) => MaterialApp(
  theme: UiTokens.theme(),
  home: Scaffold(body: Center(child: child)),
);

Finder _anyLock() => find.byWidgetPredicate(
  (w) =>
      w is Icon &&
      (w.icon == Icons.lock_rounded ||
          w.icon == Icons.lock ||
          w.icon == Icons.lock_outline),
);

void main() {
  tearDown(LessonPhaseNav.reset);

  testWidgets('LessonPhaseStrip：unlockAll 时 showHints 与 lockedSlots 都不画锁', (t) async {
    await t.pumpWidget(
      _wrap(
        const LessonPhaseStrip(
          subject: 'math',
          phase: 0,
          showHints: true,
          lockedSlots: {1, 2},
          unlockAll: true,
        ),
      ),
    );
    expect(_anyLock(), findsNothing);
    expect(find.byKey(const Key('lesson-phase-lock-1')), findsNothing);
  });

  testWidgets('LessonPhaseStrip：没开 unlockAll 时「练」「闯」仍带锁（对照）', (t) async {
    await t.pumpWidget(
      _wrap(
        const LessonPhaseStrip(
          subject: 'math',
          phase: 0,
          showHints: true,
          unlockAll: false,
        ),
      ),
    );
    expect(find.byKey(const Key('lesson-phase-lock-1')), findsOneWidget);
    expect(find.byKey(const Key('lesson-phase-lock-2')), findsOneWidget);
  });

  testWidgets('LessonPhaseStrip：unlockAll 且没有 onSelect 时点「练」不弹先学完再练', (t) async {
    await t.pumpWidget(
      _wrap(
        const LessonPhaseStrip(
          subject: 'math',
          phase: 0,
          showHints: true,
          unlockAll: true,
        ),
      ),
    );
    await t.tap(find.byKey(const Key('lesson-phase-1')));
    await t.pump();
    expect(find.byKey(const Key('lesson-phase-hint')), findsNothing);
  });

  testWidgets('LessonPhaseTabs：unlockAll 时未学也不画锁、点「闯」可切换', (t) async {
    final got = <LessonLampSlot>[];
    await t.pumpWidget(
      _wrap(
        LessonPhaseTabs(
          subject: 'math',
          current: 0,
          states: _s(),
          unlockAll: true,
          onSelect: got.add,
        ),
      ),
    );
    expect(_anyLock(), findsNothing);
    await t.tap(find.byKey(const Key('lesson-phase-2')));
    await t.pumpAndSettle();
    expect(got, [LessonLampSlot.dare]);
  });

  testWidgets('LessonScaffold：unlockAll 的课页胶囊没有锁', (t) async {
    LessonPhaseNav.install(
      LessonPhaseNav(
        states: () => _s(),
        open: (_) {},
        unlockAll: true,
        route: null,
        enabled: () => true,
      ),
    );
    await t.pumpWidget(
      MaterialApp(
        theme: UiTokens.theme(),
        home: LessonScaffold(
          subject: 'math',
          title: '只有加减或只有乘除',
          phase: 0,
          onClose: () {},
          body: const SizedBox.expand(),
        ),
      ),
    );
    expect(_anyLock(), findsNothing);
  });
}
