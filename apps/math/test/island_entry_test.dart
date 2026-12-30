import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_math/entry.dart';
import 'package:lelexue_math/unlock/island_entry_page.dart';
import 'package:lelexue_math/unlock/island_unlock.dart';
import 'package:shared/core/core.dart';

final _island2 = mathIslands.firstWhere((i) => i.number == 2);

void main() {
  testWidgets('第 2 岛入口在等级 1 时锁定并提示升级', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: MathEntry(userId: UserId('dev-test'), onExit: () {}),
      ),
    );
    expect(find.text('第二单元 混合运算'), findsOneWidget);
    expect(find.text('升到 2 级开放'), findsOneWidget);

    await tester.tap(find.byKey(const Key('math-island-2')));
    await tester.pumpAndSettle();
    expect(find.text('「混合运算」还没有开放。'), findsOneWidget);
    expect(find.text('升到 2 级开放。当前等级 1。'), findsOneWidget);
    expect(find.byKey(const Key('math-unit01')), findsNothing);
  });

  testWidgets('等级达到门槛后入口页显示开放状态，只有入口没有关卡', (tester) async {
    await tester.pumpWidget(
      MaterialApp(home: IslandEntryPage(island: _island2, level: 2)),
    );
    expect(find.text('欢迎来到「混合运算」。'), findsOneWidget);
    expect(find.text('这个单元的关卡即将上线，敬请期待。'), findsOneWidget);
    expect(find.byType(ElevatedButton), findsNothing);
  });

  testWidgets('锁定入口页不显示任何开始按钮', (tester) async {
    await tester.pumpWidget(
      MaterialApp(home: IslandEntryPage(island: _island2, level: 1)),
    );
    expect(find.text('升到 2 级开放。当前等级 1。'), findsOneWidget);
    expect(find.byType(ElevatedButton), findsNothing);
  });
}
