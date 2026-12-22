import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/ui/shop_page.dart';
import 'package:material_ui/material_ui.dart';

/// EN-T-325：商店交易冒烟——390、1280 宽能打开、不空白，
/// 用测试题库答完能玩到结算页并显示结果。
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

void main() {
  for (final width in [390.0, 1280.0]) {
    testWidgets('商店交易：${width.toInt()} 宽能打开、玩到结算页', (tester) async {
      tester.view.physicalSize = Size(width, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          home: ShopPage(
            assetPath: 'assets/data/pep/unit1.json',
            bankSource: _bank(),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text('题1'), findsOneWidget, reason: '整屏空白：没有题面');
      for (var i = 0; i < 3; i++) {
        await tester.tap(find.byKey(const Key('ch-option-0')));
        await tester.pumpAndSettle();
      }
      expect(tester.takeException(), isNull);
      expect(find.byKey(const Key('shop-result')), findsOneWidget);
      expect(find.text('买卖成功！成交 3 / 3 笔'), findsOneWidget);
    });
  }
}
