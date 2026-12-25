import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/ui/gate_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/settlement_panel.dart';

/// EN-T-325：机关门冒烟——390、1280 宽能打开、不空白，
/// 用测试题库答完能玩到结算页并显示结果。
String _bank() => jsonEncode({
  'questions': [
    for (var i = 1; i <= 3; i++)
      {
        'id': 'g$i',
        'itemType': 'transform',
        'level': 2,
        'stem': {'text': '题$i'},
        'answer': {
          'kind': 'text',
          'accepted': ['ok$i'],
        },
        'explanation': {'text': '解释$i'},
      },
  ],
});

void main() {
  for (final width in [390.0, 1280.0]) {
    testWidgets('机关门：${width.toInt()} 宽能打开、玩到结算页', (tester) async {
      tester.view.physicalSize = Size(width, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          home: GatePage(
            assetPath: 'assets/data/pep/unit1.json',
            bankSource: _bank(),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text('题1'), findsWidgets, reason: '整屏空白：没有题面');
      for (var i = 1; i <= 3; i++) {
        await tester.enterText(find.byKey(const Key('tf-input')), 'ok$i');
        await tester.pump();
        await tester.tap(find.byKey(const Key('tf-submit')));
        await tester.pumpAndSettle();
      }
      expect(tester.takeException(), isNull);
      expect(find.byType(SettlementPanel), findsOneWidget);
    });
  }
}
