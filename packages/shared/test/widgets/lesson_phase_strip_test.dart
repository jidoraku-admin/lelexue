// S-76-c：学/练/闯指示条行为——默认只指示不可点；传 onSelect 才可点并跳转。
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart';

Widget _wrap(Widget child) => MaterialApp(
      theme: UiTokens.theme(),
      home: Scaffold(body: Center(child: child)),
    );

void main() {
  testWidgets('默认不可点：点击无反应', (tester) async {
    await tester.pumpWidget(
        _wrap(const LessonPhaseStrip(subject: 'physics', phase: 1)));
    await tester.tap(find.byKey(const Key('lesson-phase-2')));
    await tester.pump();
    expect(find.text('闯'), findsOneWidget);
  });

  testWidgets('传 onSelect：点击回调对应环节', (tester) async {
    int? got;
    await tester.pumpWidget(_wrap(LessonPhaseStrip(
        subject: 'chinese', phase: 0, onSelect: (i) => got = i)));
    await tester.tap(find.byKey(const Key('lesson-phase-2')));
    expect(got, 2);
  });

  testWidgets('读屏播报第几步与当前', (tester) async {
    final h = tester.ensureSemantics();
    await tester
        .pumpWidget(_wrap(const LessonPhaseStrip(subject: 'math', phase: 1)));
    expect(find.bySemanticsLabel('第 2 步，共 3 步：练，当前'), findsOneWidget);
    expect(find.bySemanticsLabel('第 1 步，共 3 步：学，已完成'), findsOneWidget);
    h.dispose();
  });

  testWidgets('宽屏 1280：LessonScaffold 内容居中不撑满', (tester) async {
    tester.view.devicePixelRatio = 1;
    await tester.binding.setSurfaceSize(const Size(1280, 800));
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(MaterialApp(
      theme: UiTokens.theme(),
      home: LessonScaffold(
        subject: 'physics',
        title: 't',
        onClose: () {},
        body: const SizedBox.expand(),
      ),
    ));
    final r = tester.getRect(find.byKey(const Key('lx-content-frame')));
    expect(r.width, LxContentFrame.defaultMaxWidth);
    expect(r.center.dx, 640);
  });

  Future<void> hint(WidgetTester tester, Size size) async {
    tester.view.devicePixelRatio = 1;
    await tester.binding.setSurfaceSize(size);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(MaterialApp(
      theme: UiTokens.theme(),
      home: LessonScaffold(
        subject: 'chinese',
        title: 't',
        phase: 1,
        onClose: () {},
        body: const SizedBox.expand(),
      ),
    ));
    await tester.tap(find.byKey(const Key('lesson-phase-2')));
    await tester.pump();
    expect(find.text('先练完再闯'), findsOneWidget);
    await tester.tap(find.byKey(const Key('lesson-phase-0')));
    await tester.pump();
    expect(find.text('这一步已完成'), findsOneWidget);
    expect(find.byKey(const Key('lesson-phase-lock-2')), findsOneWidget);
    expect(find.byKey(const Key('lesson-phase-lock-1')), findsNothing);
    // S-80-b：提示在被点药丸正下方，不在屏幕底部。
    final pill = tester.getRect(find.byKey(const Key('lesson-phase-0')));
    final bubble = tester.getRect(find.byKey(const Key('lesson-phase-hint')));
    expect(bubble.top, greaterThanOrEqualTo(pill.bottom));
    expect(bubble.top, lessThan(pill.bottom + 20));
    await tester.pump(LessonPhaseStrip.hintDuration);
    await tester.pump();
  }

  testWidgets('S-80-a：360×640 点闯/学出现提示', (t) => hint(t, const Size(360, 640)));
  testWidgets('S-80-a：宽屏点闯/学出现提示', (t) => hint(t, const Size(1280, 800)));

  testWidgets('S-80-a：学阶段点练提示先学完再练；传 onPhaseSelect 则回调', (tester) async {
    await tester.pumpWidget(MaterialApp(
      theme: UiTokens.theme(),
      home: LessonScaffold(
          subject: 'math', title: 't', onClose: () {}, body: const SizedBox()),
    ));
    await tester.tap(find.byKey(const Key('lesson-phase-1')));
    await tester.pump();
    expect(find.text('先学完再练'), findsOneWidget);
    int? got;
    await tester.pumpWidget(MaterialApp(
      theme: UiTokens.theme(),
      home: LessonScaffold(
          subject: 'math',
          title: 't',
          onClose: () {},
          onPhaseSelect: (i) => got = i,
          body: const SizedBox()),
    ));
    await tester.tap(find.byKey(const Key('lesson-phase-2')));
    expect(got, 2);
    await tester.pump(LessonPhaseStrip.hintDuration);
    await tester.pump();
  });

  testWidgets('S-80-b：提示至少停留 2.5 秒，之后消失', (tester) async {
    await tester.pumpWidget(MaterialApp(
      theme: UiTokens.theme(),
      home: LessonScaffold(
          subject: 'math', title: 't', onClose: () {}, body: const SizedBox()),
    ));
    await tester.tap(find.byKey(const Key('lesson-phase-2')));
    await tester.pump();
    expect(find.byKey(const Key('lesson-phase-hint')), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 2400));
    expect(find.byKey(const Key('lesson-phase-hint')), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 700));
    await tester.pump();
    expect(find.byKey(const Key('lesson-phase-hint')), findsNothing);
    expect(LessonPhaseStrip.hintDuration.inMilliseconds,
        greaterThanOrEqualTo(2500));
  });
}
