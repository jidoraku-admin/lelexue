import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_math/entry.dart';
import 'package:lelexue_math/mastery/mastery_tracker.dart';
import 'package:lelexue_math/xp/xp_ledger.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/core/core.dart';

Widget _host({XpLedger? ledger}) => MaterialApp(
      home: MathEntry(
        userId: UserId('dev-test'),
        onExit: () {},
        ledger: ledger,
      ),
    );

/// 制造 [n] 次经验（每个掌握 10 经验，默认每级 50 经验）。
XpLedger _ledgerWithMasteries(int n) {
  final ledger = XpLedger();
  ledger.award([
    for (var i = 1; i <= n; i++)
      MasteryDraft(
        knowledgePointId: 'math.g3.v1.u01.k00$i',
        level: 1,
        attempts: 5,
        correct: 5,
      ),
  ]);
  return ledger;
}

void main() {
  testWidgets('1 级时第 2 岛锁定，显示「升到 2 级开放」', (tester) async {
    await tester.pumpWidget(_host());
    expect(find.text('第 2 单元 混合运算 · 升到 2 级开放'), findsOneWidget);
    expect(find.text('等级 1｜经验 0'), findsOneWidget);
  });

  testWidgets('点击锁定岛只提示，不进入任何页面', (tester) async {
    await tester.pumpWidget(_host());
    await tester.tap(find.byKey(const Key('math-island-2')));
    await tester.pump();
    expect(find.text('升到 2 级开放'), findsOneWidget);
    expect(find.textContaining('本单元关卡待开发'), findsNothing);
  });

  testWidgets('达到 2 级后第 2 岛开放，进入只显示入口页，无关卡', (tester) async {
    // 5 个掌握 = 50 经验 = 2 级。
    await tester.pumpWidget(_host(ledger: _ledgerWithMasteries(5)));
    expect(find.text('等级 2｜经验 50'), findsOneWidget);
    expect(find.text('第 2 单元 混合运算（入口）'), findsOneWidget);

    await tester.tap(find.byKey(const Key('math-island-2')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('island-2-guide')), findsOneWidget);
    expect(find.text('本单元关卡待开发。'), findsOneWidget);
    expect(find.byKey(const Key('prompt')), findsNothing);
  });
}
