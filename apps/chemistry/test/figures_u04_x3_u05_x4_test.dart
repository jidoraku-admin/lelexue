// 净水器（课本图 4-12）与简易供氧器（拓展示意）配图：数据关系、可点按、两种状态说明一致。
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chemistry/slices/learn/figures/figures_u4_7.dart';
import 'package:lelexue_chemistry/slices/learn/figures/u04/purifier_model.dart';
import 'package:lelexue_chemistry/slices/learn/figures/u05/oxygen_supply_model.dart';

Future<void> _pump(WidgetTester t, String key) => t.pumpWidget(
  MaterialApp(
    home: Scaffold(
      body: SizedBox(
        width: 900,
        height: 700,
        child: Builder(builder: kFiguresU4to7[key]!),
      ),
    ),
  ),
);

void main() {
  test('净水器出水随水流变清；课本图只有一层活性炭，自制的标拓展', () {
    expect(outletColor(0), isNot(outletColor(1)));
    expect(purifierNote(PurifierKind.textbook, 0.5), contains('向上'));
    expect(purifierNote(PurifierKind.textbook, 0.5), isNot(contains('石英砂')));
    expect(purifierNote(PurifierKind.homemade, 0), contains('拓展'));
    expect(purifierNote(PurifierKind.textbook, 1), contains('不能直接饮用'));
  });

  test('供氧器：不加二氧化锰几乎不产气，加了才快；说明随之变化', () {
    expect(oxygenOut(1, true), greaterThan(oxygenOut(1, false) * 5));
    expect(oxygenSupplyNote(1, false), contains('很慢'));
    expect(oxygenSupplyNote(1, true), contains('催化剂'));
  });

  testWidgets('净水器图可切换、拖动，说明跟着变', (t) async {
    await _pump(t, 'u04.x3#2');
    expect(find.textContaining('课本没有这张图'), findsWidgets);
    await t.tap(find.byKey(const ValueKey('pur-k-0')));
    await t.pump();
    expect(find.textContaining('向上流过一层活性炭'), findsOneWidget);
    await t.drag(find.byType(Slider), const Offset(300, 0));
    await t.pump();
  });

  testWidgets('供氧器图可切换、拖动，说明跟着变', (t) async {
    await _pump(t, 'u05.x4#3');
    await t.tap(find.byKey(const ValueKey('o2s-m-0')));
    await t.pump();
    await t.drag(find.byType(Slider), const Offset(900, 0));
    await t.pump();
    expect(find.textContaining('几乎没有氧气'), findsOneWidget);
    await t.tap(find.byKey(const ValueKey('o2s-m-1')));
    await t.pump();
    expect(find.textContaining('催化剂'), findsOneWidget);
  });
}
