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
    expect(find.text('词卡拖拼'), findsOneWidget);
    // EN-T-513：真玩评分不合格的小游戏已下线。
    for (final t in ['翻卡配对', '青蛙吃虫', '看图选词', '对话分支', '跟读']) {
      expect(find.text(t), findsNothing, reason: t);
    }
    // EN-T-286：大厅卡片改用共通 LxCard，不再使用 ListTile。
    expect(find.byType(LxCard), findsWidgets);
    expect(find.byType(ListTile), findsNothing);
  });

  // EN-T-505：本单元没有数据的游戏不显示（原来灰掉写「敬请期待」，像内部备注）。
  for (final n in [1, 2, 3, 4, 5, 6]) {
    testWidgets('Unit $n 大厅没有「敬请期待」', (tester) async {
      tester.view.physicalSize = const Size(800, 6000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          home: GameHubPage(assetPath: 'assets/data/pep/unit$n.json'),
        ),
      );
      for (var i = 0; i < 4; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 250)),
        );
        await tester.pumpAndSettle();
        expect(find.text('敬请期待', skipOffstage: false), findsNothing);
      }
    });
  }
}
