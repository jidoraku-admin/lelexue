import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_physics/main.dart';
import 'package:material_ui/material_ui.dart';

// PH-IN-81⑧：游戏页标题在手机宽度下完整显示、不被截断的截图（决定 0094）。
void main() {
  testWidgets('PH-IN-81⑧ 刻度尺读数页标题 390 宽完整显示（golden 截图）', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const PhysicsFirstSliceApp());
    await tester.pumpAndSettle();
    final f = find.textContaining('长度和时间的测量 · ');
    expect(f, findsOneWidget);
    expect(tester.renderObject<RenderParagraph>(f).didExceedMaxLines, isFalse);
    await expectLater(
      find.byType(PhysicsFirstSliceApp),
      matchesGoldenFile('goldens/ph_in_81_title_full.png'),
    );
  });
}
