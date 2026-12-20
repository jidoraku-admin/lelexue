import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chemistry/entry.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/core/core.dart';

// C1-10-a：hub 调用 buildSubjectEntry，化学入口接收 UserId 并可返回。
void main() {
  testWidgets('入口接收 UserId 后显示化学首页，返回按钮调用 onExit', (tester) async {
    var exited = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: buildSubjectEntry(
          userId: UserId('u-entry-1'),
          subject: SubjectCode.chemistry,
          onExit: () => exited++,
        ),
      ),
    );
    await tester.pump();
    expect(find.text('乐乐学·化学'), findsOneWidget);
    expect(find.text('学习进度'), findsOneWidget);
    await tester.tap(find.byIcon(Icons.arrow_back_rounded));
    expect(exited, 1);
  });
}
