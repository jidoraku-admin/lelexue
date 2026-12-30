// 加热高锰酸钾制氧装置图：四步点选与说明文字。
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chemistry/slices/learn/figures/figures_u1_3.dart';
import 'package:lelexue_chemistry/slices/learn/figures/u02/fig_u02_l3_kmno4.dart';

void main() {
  testWidgets('加热高锰酸钾制氧：四步依次点选，说明与规范一致', (t) async {
    t.view.physicalSize = const Size(560, 420);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    expect(kFiguresU1to3.containsKey('u02.l3#3'), isTrue);
    await t.pumpWidget(const MaterialApp(home: Scaffold(body: Kmno4Figure())));
    expect(find.textContaining('略向下'), findsOneWidget);
    expect(find.textContaining('三分之一'), findsOneWidget);
    expect(find.textContaining('棉花'), findsOneWidget);
    await t.tap(find.text('加热'));
    await t.pump();
    expect(find.textContaining('外焰'), findsOneWidget);
    await t.tap(find.text('收集'));
    await t.pump();
    expect(find.textContaining('连续均匀'), findsOneWidget);
    await t.tap(find.text('收工'));
    await t.pump();
    expect(find.textContaining('先把导管移出水面，再熄灭酒精灯'), findsOneWidget);
    final chips = t.widgetList<ChoiceChip>(find.byType(ChoiceChip)).toList();
    expect(chips.map((c) => c.selected).toList(), [false, false, false, true]);
  });
}
