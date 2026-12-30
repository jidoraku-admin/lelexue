import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:lelexue_physics/main.dart';

// PH-IN-44：游戏页顶部标题在 390、1280 宽下不得被截断（不出现省略）。
void main() {
  for (final w in [390.0, 1280.0]) {
    testWidgets('P1 刻度尺读数页标题在 ${w.toInt()} 宽不被截断', (tester) async {
      tester.view.physicalSize = Size(w, 2400);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(const PhysicsFirstSliceApp());
      await tester.pumpAndSettle();
      final f = find.textContaining('长度和时间的测量 · ');
      expect(f, findsOneWidget);
      final t = tester.renderObject<RenderParagraph>(f);
      expect(t.didExceedMaxLines, isFalse);
      expect(find.textContaining('第一章 机械运动 ·'), findsNothing);
    });
  }
}
