import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/ui/gate_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/settlement_panel.dart';

/// EN-T-392：⑧机关门结算页 golden（决定 0094）——答完守卫到统一结算页后截图。
void main() {
  testWidgets('机关门：玩到结算页并截图', (tester) async {
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 900);
    final bank = jsonEncode({
      'questions': [
        for (var i = 1; i <= 3; i++)
          {
            'id': 'g$i',
            'itemType': 'transform',
            'level': 2,
            'stem': {'text': 'I am a student. (变一般疑问句) $i'},
            'answer': {
              'kind': 'text',
              'accepted': ['ok$i'],
            },
            'explanation': {'text': '把 am 提到句首：Are you a student?'},
          },
      ],
    });
    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        home: GatePage(
          assetPath: 'assets/data/pep/unit1.json',
          bankSource: bank,
        ),
      ),
    );
    await tester.pumpAndSettle();
    for (var i = 1; i <= 3; i++) {
      await tester.enterText(find.byKey(const Key('tf-input')), 'ok$i');
      await tester.pump();
      await tester.tap(find.byKey(const Key('tf-submit')));
      await tester.pumpAndSettle();
    }
    expect(find.byType(SettlementPanel), findsOneWidget);
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/gate_result.png'),
    );
  });
}
