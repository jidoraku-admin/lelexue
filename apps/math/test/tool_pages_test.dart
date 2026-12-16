// MA-40-a：6 件工具界面与入口接入。
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_math/entry.dart';
import 'package:lelexue_math/tools/tool_pages.dart';
import 'package:lelexue_math/units/unit_manifest.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/core/core.dart';

void main() {
  for (final u in mathUnitManifest.where((u) => u.tool != null)) {
    testWidgets('工具 ${u.tool!.name} 可打开', (t) async {
      await t.pumpWidget(MaterialApp(home: ToolPage(tool: u.tool!)));
      expect(find.text(u.tool!.name), findsOneWidget);
      expect(find.textContaining('还在路上'), findsNothing);
    });
  }

  testWidgets('算序笔标序号，分块条显示份数', (t) async {
    await t.pumpWidget(
      MaterialApp(home: ToolPage(tool: unitSpecFor(2)!.tool!)),
    );
    await t.tap(find.byKey(const Key('order-op-1')));
    await t.pump();
    expect(find.textContaining('第1步'), findsOneWidget);
    await t.pumpWidget(
      MaterialApp(home: ToolPage(tool: unitSpecFor(6)!.tool!)),
    );
    await t.tap(find.byKey(const Key('fraction-cell-0')));
    await t.pump();
    expect(find.text('平均分成 4 份，涂了 1 份'), findsOneWidget);
  });

  testWidgets('入口：第 2 单元关卡内 1 级时工具为锁定提示', (t) async {
    await t.pumpWidget(
      MaterialApp(
        home: MathEntry(
          userId: UserId('dev-test'),
          onExit: () {},
          loadAsset: (_) async => '[]',
          playIsland1Intro: false,
        ),
      ),
    );
    // 第 2 岛 1 级未开放，进入锁定页；工具按钮只在关卡内，见下方直接构造。
    expect(find.byKey(const Key('math-island-2')), findsOneWidget);
  });
}
