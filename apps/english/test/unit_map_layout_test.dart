import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/data/speech_player.dart';
import 'package:lelexue_english/ui/unit_map_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// EN-T-237：单元页在 360、390、1280 宽下的布局自查。
void main() {
  testWidgets('单元页 360/390/1280 宽：按钮不竖排、内容区不超过 840、菜单带文字', (tester) async {
    addTearDown(tester.view.reset);
    for (final w in [360.0, 390.0, 1280.0]) {
      SharedPreferences.setMockInitialValues({});
      SpeechPlayer.enabled = false;
      tester.view.physicalSize = Size(w, 800);
      tester.view.devicePixelRatio = 1;
      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(
        const MaterialApp(
          home: UnitMapPage(assetPath: 'assets/data/pep/unit1.json'),
        ),
      );
      for (var i = 0; i < 10; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 50)),
        );
        await tester.pump(const Duration(milliseconds: 200));
      }

      for (final label in ['动画开场', '小游戏', '新学讲解', '题型挑战']) {
        final f = find.text(label);
        await tester.ensureVisible(f);
        final size = tester.getSize(f);
        expect(size.height, lessThan(30), reason: '$label 不应逐字竖排');
        expect(size.width, greaterThan(40));
      }
      final list = tester.getSize(find.byType(ListView).first);
      expect(list.width, lessThanOrEqualTo(840));
      expect(find.text('菜单'), findsOneWidget);
      // EN-T-490 ⑥：数据无场景文字/角色时不留空白场景卡。
      expect(
        find.byKey(const ValueKey<String>('unit-scenario-card')),
        findsNothing,
      );
      await tester.tap(find.byKey(const ValueKey<String>('unit-menu')));
      await tester.pumpAndSettle();
      for (final t in ['今日集结', '讲解卡', '我的收集', '复习', '知识点学情']) {
        expect(find.text(t), findsOneWidget);
      }
      // 关闭菜单，进入下一个宽度。
      await tester.tapAt(const Offset(5, 5));
      await tester.pumpAndSettle();
    }
  });
}
