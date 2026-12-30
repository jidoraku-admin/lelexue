import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/settlement_panel.dart';

Widget _wrap(Widget c) => MaterialApp(home: Scaffold(body: c));

void main() {
  testWidgets('backAsLink：主=下一步，次=再来一次，回到课为小字链接且点击区≥44', (t) async {
    var next = 0, replay = 0, back = 0;
    await t.pumpWidget(_wrap(SettlementPanel(
      firstTryCorrect: 5,
      total: 6,
      backAsLink: true,
      nextLabel: '下一步：练',
      replayLabel: '再来一次',
      onNext: () => next++,
      onReplay: () => replay++,
      onBackToLesson: () => back++,
    )));
    expect(find.text('下一步：练'), findsOneWidget);
    expect(find.text('再来一次'), findsOneWidget);
    expect(find.text('再玩一组'), findsNothing);
    expect(find.widgetWithText(TextButton, '回到课'), findsOneWidget);
    final size = t.getSize(find.widgetWithText(TextButton, '回到课'));
    expect(size.height, greaterThanOrEqualTo(44));
    expect(size.width, greaterThanOrEqualTo(44));
    await t.tap(find.text('下一步：练'));
    await t.tap(find.text('再来一次'));
    await t.tap(find.text('回到课'));
    expect([next, replay, back], [1, 1, 1]);
  });

  testWidgets('默认：回到课仍是次按钮，文案不变', (t) async {
    await t.pumpWidget(_wrap(SettlementPanel(
      firstTryCorrect: 5,
      total: 6,
      onNext: () {},
      onReplay: () {},
      onBackToLesson: () {},
    )));
    expect(find.text('再玩一组'), findsOneWidget);
    expect(find.text('回到课'), findsOneWidget);
    expect(find.byType(TextButton), findsNothing);
  });

  testWidgets('自定义 backLabel/replayLabel（非 link）', (t) async {
    await t.pumpWidget(_wrap(SettlementPanel(
      firstTryCorrect: 5,
      total: 6,
      replayLabel: '再来一次',
      backLabel: '返回',
      onReplay: () {},
      onBackToLesson: () {},
    )));
    expect(find.text('再来一次'), findsOneWidget);
    expect(find.text('返回'), findsOneWidget);
  });
}
