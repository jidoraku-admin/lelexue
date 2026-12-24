import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/ui/game_hub_page.dart';
import 'package:lelexue_english/ui/shop_page.dart';
import 'package:material_ui/material_ui.dart';

String _bank() => jsonEncode({
  'questions': [
    for (var i = 1; i <= 3; i++)
      {
        'id': 's$i',
        'itemType': 'choose',
        'stem': {'text': '题$i'},
        'options': [
          {'text': '对'},
          {'text': '错'},
        ],
        'answer': {'kind': 'choice', 'index': 0},
        'explanation': {'text': '解释$i'},
      },
  ],
});

Widget _page(String src) => MaterialApp(
  home: ShopPage(assetPath: 'assets/data/pep/unit1.json', bankSource: src),
);

void main() {
  testWidgets('游戏大厅可进入商店交易，真实题库出交易', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: GameHubPage(assetPath: 'assets/data/pep/unit1.json'),
      ),
    );
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 300)),
    );
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('商店交易'), 200);
    await tester.ensureVisible(find.text('商店交易'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('商店交易'));
    await tester.pump();
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 300)),
    );
    await tester.pumpAndSettle();
    expect(find.byType(ShopPage), findsOneWidget);
    expect(find.byKey(const Key('shop-progress')), findsOneWidget);
  });

  testWidgets('选对成交，错两次告吹，成交数达标买卖成功', (tester) async {
    await tester.pumpWidget(_page(_bank()));
    await tester.pumpAndSettle();
    Future<void> pick(int i) async {
      await tester.tap(find.text(i == 0 ? '对' : '错'));
      await tester.pumpAndSettle();
    }

    await pick(0); // 第 1 笔成交
    expect(find.text('第 2 / 3 笔交易'), findsOneWidget);
    await pick(1); // 第 2 笔第一次错
    expect(find.byKey(const Key('shop-retry')), findsOneWidget);
    expect(find.text('第 2 / 3 笔交易'), findsOneWidget);
    await pick(1); // 第 2 笔告吹
    expect(find.text('第 3 / 3 笔交易'), findsOneWidget);
    await pick(0); // 第 3 笔成交，共 2 笔达标
    expect(find.byKey(const Key('shop-result')), findsOneWidget);
    expect(find.textContaining('买卖成功'), findsOneWidget);
  });

  testWidgets('没有题库时显示暂无', (tester) async {
    await tester.pumpWidget(_page(jsonEncode({'questions': []})));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('shop-empty')), findsOneWidget);
  });
}
