import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/domain/shop_order_round.dart';
import 'package:lelexue_english/ui/shop_page.dart';
import 'package:material_ui/material_ui.dart';

const _goods = [
  ShopGood('pencil', '铅笔'),
  ShopGood('ruler', '尺子'),
  ShopGood('ball', '球'),
  ShopGood('cake', '蛋糕'),
  ShopGood('milk', '牛奶'),
  ShopGood('bread', '面包'),
];

Widget _page({List<ShopGood> goods = _goods}) => MaterialApp(
  home: ShopPage(assetPath: 'assets/data/pep/unit1.json', goods: goods),
);

void main() {
  for (final width in [390.0, 1280.0]) {
    testWidgets('商店交易：${width.toInt()} 宽摆商品成交，玩到结算页', (tester) async {
      tester.view.physicalSize = Size(width, 1200);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(_page());
      await tester.pumpAndSettle();
      for (var i = 0; i < 4; i++) {
        final order = tester.widget<Text>(find.byKey(const Key('shop-order')));
        final wanted = [
          for (final g in _goods)
            if (order.data!.contains('${g.en}（')) g,
        ];
        expect(wanted.length, 2);
        // 先故意放错一件：指出哪件错，不成交。
        final wrong = _goods.firstWhere((g) => !wanted.contains(g));
        await tester.tap(find.byKey(Key('shop-good-${wrong.en}')));
        await tester.pump();
        await tester.tap(find.byKey(const Key('shop-submit')));
        await tester.pump();
        expect(find.textContaining('顾客没要'), findsOneWidget);
        await tester.tap(find.byKey(Key('shop-good-${wrong.en}')));
        for (final g in wanted) {
          await tester.tap(find.byKey(Key('shop-good-${g.en}')));
        }
        await tester.pump();
        await tester.tap(find.byKey(const Key('shop-submit')));
        await tester.pumpAndSettle();
      }
      expect(tester.takeException(), isNull);
      expect(find.byKey(const Key('shop-result')), findsOneWidget);
      expect(find.text('再来一组'), findsOneWidget);
    });
  }

  testWidgets('商品不够：敬请期待并有返回键', (tester) async {
    await tester.pumpWidget(_page(goods: const [ShopGood("pen", "钢笔")]));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('shop-empty')), findsOneWidget);
    expect(find.byType(BackButton), findsOneWidget);
  });

  test('首次就对才算一次做对，空篮子不算尝试', () {
    final r = ShopOrderRound(_goods, seed: 1);
    expect(r.submit(), isFalse);
    for (final g in r.current.wanted) {
      r.toggle(g);
    }
    expect(r.submit(), isTrue);
    expect(r.firstTryCorrect, 1);
  });
}
