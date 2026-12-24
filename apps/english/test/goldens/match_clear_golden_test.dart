import 'package:flutter/services.dart' show CachingAssetBundle, rootBundle;
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/data/speech_player.dart';
import 'package:lelexue_english/ui/match_clear_page.dart';
import 'package:material_ui/material_ui.dart';

/// EN-T-392 ②：消除配对牌面截图（决定 0094 验收口径）。
void main() {
  SpeechPlayer.enabled = false;
  setUp(() => (rootBundle as CachingAssetBundle).clear());

  testWidgets('消除配对：窄屏牌面可见', (tester) async {
    tester.view.physicalSize = const Size(390, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      const MaterialApp(
        home: MatchClearPage(assetPath: 'assets/data/pep/unit1.json'),
      ),
    );
    for (var i = 0; i < 25; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 200)),
      );
      await tester.pump(const Duration(milliseconds: 100));
      if (find
          .byKey(const ValueKey('match-clear-card-0'))
          .evaluate()
          .isNotEmpty) {
        break;
      }
    }
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/match_clear_board.png'),
    );
  });
}
