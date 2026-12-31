import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/domain/shop_order_round.dart';
import 'package:lelexue_english/ui/shop_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart' show AudioCaption;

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

/// 顾客点单是一句英文（「Pencil and ruler, please.」），从字幕组件的文字里读出要的商品。
List<ShopGood> _wanted(WidgetTester tester) {
  final text = tester
      .widget<AudioCaption>(find.byKey(const Key('shop-order')))
      .text
      .toLowerCase();
  return [
    for (final g in _goods)
      if (RegExp('\\b${g.en}\\b').hasMatch(text)) g,
  ];
}

void main() {
  setUp(() => ShopPage.heardDelay = Duration.zero);

  for (final width in [390.0, 1280.0]) {
    testWidgets('商店交易：${width.toInt()} 宽听单、挑货、成交，玩到结算页', (tester) async {
      tester.view.physicalSize = Size(width, 1200);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(_page());
      await tester.pumpAndSettle();
      for (var i = 0; i < 4; i++) {
        final wanted = _wanted(tester);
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
      expect(find.textContaining('一组'), findsOneWidget);
    });
  }

  testWidgets('没听完顾客点单前不能挑货，也不显示中文点单（EN-T-586）', (tester) async {
    ShopPage.heardDelay = const Duration(seconds: 5);
    await tester.pumpWidget(_page());
    await tester.pump();
    await tester.pump();
    final wanted = _wanted(tester);
    for (final g in wanted) {
      expect(find.textContaining(g.zh), findsNothing, reason: '不能直接写中文点单');
    }
    await tester.tap(find.byKey(Key('shop-good-${wanted.first.en}')));
    await tester.pump();
    expect(find.textContaining('先听顾客点了什么'), findsOneWidget);
    expect(find.byKey(const Key('shop-listen-first')), findsOneWidget);
    // 听完（等够时间）后才能挑。
    await tester.pump(const Duration(seconds: 6));
    expect(find.byKey(const Key('shop-listen-first')), findsNothing);
    await tester.tap(find.byKey(Key('shop-good-${wanted.first.en}')));
    await tester.pump();
    expect(find.textContaining('篮子：${wanted.first.en}'), findsOneWidget);
  });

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
