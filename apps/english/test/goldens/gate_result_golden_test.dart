import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/data/speech_player.dart';
import 'package:lelexue_english/ui/gate_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/settlement_panel.dart';

/// EN-T-392：⑧机关门结算页 golden（决定 0094）——答完守卫到统一结算页后截图。
void main() {
  // 句子有配音后会真去播，测试环境没有播放插件：关掉朗读（EN-T-726）。
  SpeechPlayer.enabled = false;
  testWidgets('机关门：玩到结算页并截图', (tester) async {
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 900);
    final bank = jsonEncode({
      'units': {
        'unit1': {
          'doors': [
            for (var i = 1; i <= 3; i++)
              {
                'id': 'g$i',
                'word': 'ear',
                'pattern': 'I have two ___.',
                'keys': [
                  'I have two ears.',
                  'I have two hands.',
                  'I am two ears.',
                ],
                'explain': 'ear 前面用 two，要用复数 ears。',
              },
          ],
        },
      },
    });
    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        home: GatePage(
          assetPath: 'assets/data/pep/unit1.json',
          doorsSource: bank,
          seed: 1,
        ),
      ),
    );
    await tester.pumpAndSettle();
    for (var i = 1; i <= 3; i++) {
      await tester.tap(find.byKey(const Key('gate-key-I have two ears.')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('gate-next')));
      await tester.pumpAndSettle();
    }
    expect(find.byType(SettlementPanel), findsOneWidget);
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/gate_result.png'),
    );
  });
}
