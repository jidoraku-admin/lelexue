import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chemistry/entry.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/core/core.dart';

// C-IN-9：首页内容区 <1000 最大 840 居中（≥1000 双栏），入口为左对齐、行高≥56 的卡片。
void main() {
  for (final w in [360.0, 390.0, 1280.0]) {
    testWidgets('宽 $w：入口一行小胶囊，高 44–48', (tester) async {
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
      // 三个入口收成一行小胶囊：高 44–48，同一行，不占满首屏。
      final size = tester.getSize(
        find.ancestor(of: find.text('学习进度'), matching: find.byType(Material)).first,
      );
      expect(size.height, inInclusiveRange(44, 48));
      final tops = {
        for (final t in ['学习进度', '知识卡册', '复习与提高'])
          if (find.text(t).evaluate().isNotEmpty)
            tester.getTopLeft(find.text(t)).dy.round(),
      };
      expect(tops.length, 1);
    });
  }
}
