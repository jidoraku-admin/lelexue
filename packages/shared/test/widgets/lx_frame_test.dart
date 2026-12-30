import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart';

Widget _scaffold() => MaterialApp(
      theme: UiTokens.theme(),
      home: LessonScaffold(
        subject: 'math',
        title: '加法',
        step: 1,
        total: 4,
        onClose: () {},
        body: const Text('题干'),
      ),
    );

void main() {
  testWidgets('版心：1280 宽居中、限宽并放大字号', (tester) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(_scaffold());
    final box = tester.getRect(find.byKey(const Key('lx-content-frame')));
    expect(box.width, LxContentFrame.defaultMaxWidth);
    expect(box.center.dx, closeTo(640, 0.5));
    final ctx = tester.element(find.text('题干'));
    expect(MediaQuery.textScalerOf(ctx).scale(10), closeTo(12.5, 0.01));
  });

  testWidgets('版心：390 宽行为不变', (tester) async {
    tester.view.physicalSize = const Size(390, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(_scaffold());
    expect(find.byKey(const Key('lx-content-frame')), findsNothing);
    final ctx = tester.element(find.text('题干'));
    expect(MediaQuery.textScalerOf(ctx).scale(10), 10);
  });
}
