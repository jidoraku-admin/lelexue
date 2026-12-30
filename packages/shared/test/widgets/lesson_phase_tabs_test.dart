// 共用学练闯胶囊：能点就切换（半途先确认）、锁住提示、unlockAll 不上锁、闯关页高亮闯。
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

void main() {
  tearDown(LessonPhaseNav.reset);

  testWidgets('练页点「学」：半途先确认，确认后才切换', (tester) async {
    final got = <LessonLampSlot>[];
    await tester.pumpWidget(_wrap(LessonPhaseTabs(
      subject: 'math',
      current: 1,
      states: _s(l: true),
      isMidPlay: () => true,
      onSelect: got.add,
    )));
    await tester.tap(find.byKey(const Key('lesson-phase-0')));
    await tester.pumpAndSettle();
    expect(find.text('要离开吗？'), findsOneWidget);
    expect(got, isEmpty);
    await tester.tap(find.byKey(const Key('lesson-leave-stay')));
    await tester.pumpAndSettle();
    expect(got, isEmpty);
    await tester.tap(find.byKey(const Key('lesson-phase-0')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('lesson-leave-ok')));
    await tester.pumpAndSettle();
    expect(got, [LessonLampSlot.learn]);
  });

  testWidgets('没玩到一半：直接切换，不弹确认', (tester) async {
    final got = <LessonLampSlot>[];
    await tester.pumpWidget(_wrap(LessonPhaseTabs(
      subject: 'math',
      current: 1,
      states: _s(l: true),
      onSelect: got.add,
    )));
    await tester.tap(find.byKey(const Key('lesson-phase-0')));
    await tester.pumpAndSettle();
    expect(got, [LessonLampSlot.learn]);
    expect(find.text('要离开吗？'), findsNothing);
  });

  testWidgets('点锁住的「闯」：提示还差什么，不切换', (tester) async {
    final got = <LessonLampSlot>[];
    await tester.pumpWidget(_wrap(LessonPhaseTabs(
      subject: 'math',
      current: 1,
      states: _s(l: true),
      onSelect: got.add,
    )));
    expect(find.byKey(const Key('lesson-phase-lock-2')), findsOneWidget);
    await tester.tap(find.byKey(const Key('lesson-phase-2')));
    await tester.pump();
    expect(find.text('再把练习拿到 1 星，闯关就开了'), findsOneWidget);
    expect(got, isEmpty);
  });

  testWidgets('unlockAll：不上锁，点闯直接切换', (tester) async {
    final got = <LessonLampSlot>[];
    await tester.pumpWidget(_wrap(LessonPhaseTabs(
      subject: 'math',
      current: 0,
      states: _s(),
      unlockAll: true,
      onSelect: got.add,
    )));
    expect(find.byKey(const Key('lesson-phase-lock-1')), findsNothing);
    expect(find.byKey(const Key('lesson-phase-lock-2')), findsNothing);
    await tester.tap(find.byKey(const Key('lesson-phase-2')));
    await tester.pump();
    expect(got, [LessonLampSlot.dare]);
  });

  testWidgets('本课没有闯关：闯药丸与锁整个不出现，只剩学、练', (tester) async {
    final got = <LessonLampSlot>[];
    await tester.pumpWidget(_wrap(LessonPhaseTabs(
      subject: 'english',
      current: 1,
      states: judgeLessonLamps(const LessonLampFacts(
          learned: true, practiced: true, dared: false, hasDare: false)),
      onSelect: got.add,
    )));
    expect(find.byKey(const Key('lesson-phase-2')), findsNothing);
    expect(find.text('闯'), findsNothing);
    expect(find.byIcon(Icons.lock_rounded), findsNothing);
    expect(find.bySemanticsLabel(RegExp('共 2 步')), findsWidgets);
    expect(got, isEmpty);
  });

  testWidgets('没有闯：练锁住时点一下仍给原因', (tester) async {
    await tester.pumpWidget(_wrap(LessonPhaseTabs(
      subject: 'english',
      current: 0,
      states: judgeLessonLamps(const LessonLampFacts(
          learned: false, practiced: false, dared: false, hasDare: false)),
      onSelect: (_) {},
    )));
    expect(find.byKey(const Key('lesson-phase-lock-1')), findsOneWidget);
    await tester.tap(find.byKey(const Key('lesson-phase-1')));
    await tester.pump();
    expect(find.text('先学一学这一课，练习就开了'), findsOneWidget);
  });

  testWidgets('默认 LessonPhaseStrip(showHints)：unlockAll 无锁无提示；hiddenSlots 隐藏闯',
      (tester) async {
    await tester.pumpWidget(_wrap(const LessonPhaseStrip(
        subject: 'math', phase: 0, showHints: true, unlockAll: true)));
    expect(find.byIcon(Icons.lock_rounded), findsNothing);
    await tester.tap(find.byKey(const Key('lesson-phase-1')));
    await tester.pump();
    expect(find.byKey(const Key('lesson-phase-hint')), findsNothing);
    await tester.pumpWidget(_wrap(const LessonPhaseStrip(
        subject: 'math', phase: 0, showHints: true, hiddenSlots: {2})));
    expect(find.byKey(const Key('lesson-phase-2')), findsNothing);
    expect(find.byIcon(Icons.lock_rounded), findsOneWidget);
  });

  testWidgets('LessonScaffold：登记后可点切换；闯关页高亮「闯」', (tester) async {
    final opened = <LessonLampSlot>[];
    final nav = LessonPhaseNav(
      states: () => _s(l: true, p: true),
      open: opened.add,
    );
    LessonPhaseNav.install(nav);
    await tester.pumpWidget(MaterialApp(
      theme: UiTokens.theme(),
      home: Builder(
        builder: (c) => Scaffold(
          body: TextButton(
            onPressed: () => Navigator.of(c).push(MaterialPageRoute<void>(
              builder: (_) => LessonScaffold(
                subject: 'physics',
                title: '闯关',
                phase: 2,
                step: 1,
                total: 3,
                onClose: () {},
                body: const SizedBox.expand(),
              ),
            )),
            child: const Text('go'),
          ),
        ),
      ),
    ));
    await tester.tap(find.text('go'));
    await tester.pumpAndSettle();
    expect(find.text('闯关 · 闯'), findsOneWidget);
    await tester.tap(find.byKey(const Key('lesson-phase-1')));
    await tester.pumpAndSettle();
    expect(find.text('要离开吗？'), findsOneWidget);
    await tester.tap(find.byKey(const Key('lesson-leave-ok')));
    await tester.pumpAndSettle();
    expect(opened, [LessonLampSlot.practice]);
    expect(find.text('go'), findsOneWidget, reason: '已退回课页');
  });
}
