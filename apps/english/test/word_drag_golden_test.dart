import 'package:flutter/services.dart' show CachingAssetBundle, rootBundle;
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/data/speech_player.dart';
import 'package:lelexue_english/ui/en_drag_build_view.dart';
import 'package:lelexue_english/ui/word_drag_page.dart';
import 'package:material_ui/material_ui.dart';

/// EN-T-406：决定 0094 验收口径——真点击字母块拼到结算页，并截 golden 图。
void main() {
  SpeechPlayer.enabled = false;
  setUp(() => (rootBundle as CachingAssetBundle).clear());

  testWidgets('词卡拖拼：点块入格玩到结算页', (tester) async {
    tester.view.physicalSize = const Size(900, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      const MaterialApp(
        home: WordDragPage(assetPath: 'assets/data/pep/unit1.json'),
      ),
    );
    final view = find.byType(EnBuildView);
    for (var i = 0; i < 40 && view.evaluate().isEmpty; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 200)),
      );
      await tester.pump(const Duration(milliseconds: 100));
    }
    final result = find.byKey(const ValueKey('word-drag-result'));
    var guard = 0;
    var golden = false;
    while (result.evaluate().isEmpty && guard++ < 30) {
      final n = tester.widget<EnBuildView>(view).engine.config.slots.length;
      // 块要并排成行（曾因撑满整行宽竖叠成一列，5 字母时被挤出可视区）。
      expect(
        tester.getSize(find.byKey(const ValueKey('en-drag-tray'))).height,
        lessThan(120),
      );
      for (var k = 0; k < n; k++) {
        await tester.tap(
          find.descendant(
            of: find.byKey(const ValueKey('en-drag-tray')),
            matching: find.byKey(ValueKey('part-p$k')),
          ),
        );
        await tester.pump();
      }
      if (!golden && n >= 5) {
        golden = true;
        await expectLater(
          find.byType(MaterialApp),
          matchesGoldenFile('goldens/word_drag_five_letters.png'),
        );
      }
      await tester.tap(find.text('检查'));
      await tester.pump(const Duration(seconds: 2));
      await tester.tap(find.byKey(const ValueKey('word-drag-next')));
      await tester.pump(const Duration(seconds: 2));
    }
    expect(result, findsOneWidget);
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/word_drag_result.png'),
    );
  });
}
