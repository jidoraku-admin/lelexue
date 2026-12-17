import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/ui_kit.dart';

Widget _wrap(Widget child) => MaterialApp(home: Scaffold(body: child));

void main() {
  testWidgets('结算页：知识点最多 3 个，其余折叠；无连续天数与失败字样', (tester) async {
    await tester.pumpWidget(_wrap(SettlementFrame(
      learnedNames: const ['a', 'b', 'c', 'd', 'e'],
      onPrimary: () {},
      onGrowth: () {},
    )));
    expect(find.text('这组你学会了 5 个'), findsOneWidget);
    expect(find.text('还有 2 个'), findsOneWidget);
    expect(find.text('d'), findsNothing);
    expect(find.textContaining('连续'), findsNothing);
    expect(find.textContaining('失败'), findsNothing);
    expect(find.text('再来一组'), findsOneWidget);
    expect(find.text('看看成长'), findsOneWidget);
  });

  testWidgets('结算页：无新增显示「你又练了一遍」，道理缺省不显示', (tester) async {
    await tester.pumpWidget(_wrap(SettlementFrame(
      learnedNames: const [],
      onPrimary: () {},
      onGrowth: () {},
    )));
    expect(find.text('你又练了一遍'), findsOneWidget);
    expect(find.textContaining('你刚才用到的道理'), findsNothing);
  });

  testWidgets('结算页：道理显示，两个按钮回调', (tester) async {
    var p = 0;
    var g = 0;
    await tester.pumpWidget(_wrap(SettlementFrame(
      learnedNames: const ['a'],
      principle: '先想后做',
      onPrimary: () => p++,
      onGrowth: () => g++,
    )));
    expect(find.text('你刚才用到的道理：先想后做'), findsOneWidget);
    await tester.tap(find.text('再来一组'));
    await tester.tap(find.text('看看成长'));
    expect([p, g], [1, 1]);
  });

  testWidgets('进度条：步数越界被夹到范围内', (tester) async {
    await tester.pumpWidget(_wrap(const StepProgressBar(step: 9, total: 5)));
    expect(find.text('第 5 / 5 步'), findsOneWidget);
    await tester.pumpWidget(_wrap(const StepProgressBar(step: -2, total: 5)));
    expect(find.text('第 0 / 5 步'), findsOneWidget);
  });
}
