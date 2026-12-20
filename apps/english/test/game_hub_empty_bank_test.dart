import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/ui/game_hub_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart';

/// EN-T-236②：题库为空/缺失的小游戏不在大厅列表中出现。
void main() {
  testWidgets('没有题库的单元不显示机关门等依赖题库的游戏', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: GameHubPage(assetPath: 'assets/data/no_such_unit.json'),
      ),
    );
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 300)),
    );
    await tester.pumpAndSettle();
    for (final t in ['机关门', '商店交易', '对话分支', '寻宝配对', '遗迹修复']) {
      expect(find.text(t), findsNothing, reason: t);
    }
    expect(find.text('翻卡配对'), findsOneWidget);
    // EN-T-286：大厅卡片改用共通 LxCard，不再使用 ListTile。
    expect(find.byType(LxCard), findsWidgets);
    expect(find.byType(ListTile), findsNothing);
  });
}
