import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/data/speech_player.dart';
import 'package:lelexue_english/ui/dialogue_play_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/settlement_panel.dart';

/// EN-T-392：对话摆演结算页 golden（决定 0094）——390 宽逐步选择玩到统一结算页后截图。
/// 每个文件只放一个用例：同文件内多个用例共用 rootBundle 缓存，资源会偶发读不到。
void main() {
  SpeechPlayer.enabled = false;
  testWidgets('对话摆演：玩到结算页并截图', (tester) async {
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    tester.view.devicePixelRatio = 1;
    for (final width in [390.0]) {
      tester.view.physicalSize = Size(width, 900);
      await tester.pumpWidget(
        MaterialApp(
          key: ValueKey(width),
          home: const DialoguePlayPage(assetPath: 'assets/data/pep/unit1.json'),
        ),
      );
      final line = find.byKey(const ValueKey('dialogue-play-line'));
      for (var i = 0; i < 40 && line.evaluate().isEmpty; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 200)),
        );
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(line, findsOneWidget, reason: '$width 整屏空白：没有台词');

      final done = find.byKey(const ValueKey('dialogue-play-result'));
      final next = find.byKey(const ValueKey('dialogue-play-next'));
      for (var n = 0; n < 300 && done.evaluate().isEmpty; n++) {
        if (next.evaluate().isNotEmpty) {
          await tester.tap(next);
        } else {
          // 选项里只有一个对的；错了不扣分、可重选，依次试到对为止。
          for (var c = 0; c < 4; c++) {
            final choice = find.byKey(ValueKey('dialogue-play-choice-$c'));
            if (choice.evaluate().isNotEmpty) {
              await tester.tap(choice);
              await tester.pump(const Duration(milliseconds: 100));
              if (next.evaluate().isNotEmpty) break;
            }
          }
        }
        await tester.pump(const Duration(milliseconds: 300));
        expect(tester.takeException(), isNull, reason: '$width');
      }
      expect(done, findsOneWidget, reason: '$width 没有到结算页');
      expect(find.byType(SettlementPanel), findsOneWidget);
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('goldens/dialogue_play_result.png'),
      );
    }
  });
}
