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
    await tester.pumpWidget(
        _wrap(const LessonPhaseStrip(subject: 'math', phase: 1)));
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
}
