import 'package:shared/widgets/settlement_panel.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/data/speech_player.dart';
import 'package:lelexue_english/ui/recognize_game_page.dart';
import 'package:material_ui/material_ui.dart';

/// EN-T-325：看图选词冒烟——390、1280 宽能打开、不空白，
/// 逐题作答（对错都会前进）玩到结算并显示结果。
/// 每个文件只放一个用例：同文件内多个用例共用 rootBundle 缓存，资源会偶发读不到。
void main() {
  SpeechPlayer.enabled = false;
  testWidgets('看图选词：390、1280 宽能玩到结算页', (tester) async {
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    tester.view.devicePixelRatio = 1;
    for (final width in [390.0, 1280.0]) {
      tester.view.physicalSize = Size(width, 900);
      await tester.pumpWidget(
        MaterialApp(
          key: ValueKey(width),
          home: const RecognizeGamePage(
            assetPath: 'assets/data/pep/unit1.json',
          ),
        ),
      );
      final option = find.byKey(const Key('rec-option-0'));
      for (var i = 0; i < 40 && option.evaluate().isEmpty; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 200)),
        );
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(option, findsOneWidget, reason: '$width 整屏空白：没有选项');
      expect(find.byKey(const Key('rec-picture')), findsOneWidget);

      final done = find.byKey(const Key('rec-done'));
      for (var n = 0; n < 200 && done.evaluate().isEmpty; n++) {
        if (option.evaluate().isNotEmpty) {
          await tester.tap(option);
        }
        await tester.pump(const Duration(milliseconds: 1500));
        expect(tester.takeException(), isNull, reason: '$width');
      }
      expect(done, findsOneWidget, reason: '$width 没有到结算页');
      expect(find.byType(SettlementPanel), findsOneWidget, reason: '$width');
    }
  });
}
