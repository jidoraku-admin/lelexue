import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_chemistry/slices/learn/figures/figures_u4_7.dart';
import 'package:lelexue_chemistry/slices/learn/figures/u07/burn_model.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  test('燃烧条件：三个条件缺一不可', () {
    const cold = BurnState(hot: false, oxygen: false);
    const hot = BurnState(hot: true, oxygen: false);
    const hotO2 = BurnState(hot: true, oxygen: true);
    expect(burnOf(Item.whiteP, cold).burns, isFalse);
    expect(burnOf(Item.whiteP, hot).burns, isTrue);
    expect(burnOf(Item.redP, hotO2).burns, isFalse);
    expect(burnOf(Item.whitePInWater, hot).burns, isFalse);
    expect(burnOf(Item.whitePInWater, hotO2).burns, isTrue);
    // 燃烧当且仅当三个条件都满足。
    for (final item in Item.values) {
      for (final st in [cold, hot, hotO2]) {
        expect(burnOf(item, st).burns, conditionsMet(item, st) == 3, reason: '$item');
      }
    }
  });

  testWidgets('u07 配图能构建并响应操作', (t) async {
    t.view.physicalSize = const Size(900, 1400);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    Future<void> show(String k) => t.pumpWidget(
      MaterialApp(home: Scaffold(body: SingleChildScrollView(child: Builder(builder: kFiguresU4to7[k]!)))),
    );
    await show('u07.l1#2');
    expect(find.textContaining('温度没有达到着火点'), findsWidgets);
    await t.tap(find.byKey(const Key('burn-hot-1')));
    await t.pump();
    expect(find.textContaining('铜片上的白磷：燃烧'), findsOneWidget);
    await t.tap(find.byKey(const Key('burn-o2-1')));
    await t.pump();
    expect(find.textContaining('水中的白磷：燃烧'), findsOneWidget);
    await show('u07.l1#3');
    await t.tap(find.byKey(const Key('ext-m-3')));
    await t.pump();
    expect(find.textContaining('降到可燃物的着火点以下'), findsOneWidget);
    await show('u07.a4#3');
    expect(find.textContaining('隔绝氧气'), findsWidgets);
    expect(t.takeException(), isNull);
  });
}
