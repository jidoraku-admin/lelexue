import 'package:shared/widgets/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chemistry/entry.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/core/core.dart';

// C-IN-9：首页内容区 <1000 最大 840 居中（≥1000 双栏），入口为左对齐、行高≥56 的卡片。
void main() {
  for (final w in [360.0, 390.0, 1280.0]) {
    testWidgets('宽 $w：入口卡片不超过 840，行高≥56', (tester) async {
      tester.view.physicalSize = Size(w, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          home: buildSubjectEntry(
            userId: UserId('u-layout'),
            subject: SubjectCode.chemistry,
            onExit: () {},
          ),
        ),
      );
      await tester.pump();
      final size = tester.getSize(
        find.ancestor(of: find.text('学习进度'), matching: find.byType(LxCard)),
      );
      expect(size.width, lessThanOrEqualTo(840));
      expect(size.height, greaterThanOrEqualTo(56));
      if (w > 840 && w < 1000) {
        expect(size.width, 840 - 32);
      }
      // ≥1000 双栏：入口卡在右栏（5/12），不再占满整行。
      if (w >= 1000) {
        expect(size.width, lessThan(560));
      }
    });
  }
}
