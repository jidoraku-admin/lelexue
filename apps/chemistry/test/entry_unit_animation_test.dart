import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chemistry/entry.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/core/core.dart';

// C-IN-3：单元动画入口可从 buildSubjectEntry 到达。
void main() {
  testWidgets('首页有第 2–7 单元动画入口，点击后进入动画页', (tester) async {
    tester.view.physicalSize = const Size(800, 6000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        home: buildSubjectEntry(
          userId: UserId('u-anim-1'),
          subject: SubjectCode.chemistry,
          onExit: () {},
        ),
      ),
    );
    await tester.pump();
    await tester.pump();
    expect(find.textContaining('动画 '), findsNWidgets(6));
    await tester.tap(find.text('动画 氧气的助燃性与制取'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('氧气的助燃性与制取'), findsWidgets);
    expect(find.textContaining('氧博士'), findsWidgets);
  });
}
