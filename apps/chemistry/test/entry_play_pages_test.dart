import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chemistry/entry.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/core/core.dart';

// C-IN-1：现象预测、拖拽搭建、步骤排序页可从 buildSubjectEntry 到达。
void main() {
  testWidgets('首页有三类玩法入口且可进入', (tester) async {
    tester.view.physicalSize = const Size(800, 9000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        home: buildSubjectEntry(
          userId: UserId('u-play-1'),
          subject: SubjectCode.chemistry,
          onExit: () {},
        ),
      ),
    );
    for (var i = 0; i < 5; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(find.textContaining('现象预测 '), findsWidgets);
    expect(find.textContaining('拖拽搭建 '), findsWidgets);
    expect(find.textContaining('步骤排序 '), findsWidgets);
    await tester.tap(find.textContaining('现象预测 ').first);
    await tester.pumpAndSettle();
    expect(find.textContaining('安全提示'), findsWidgets);
  });
}
