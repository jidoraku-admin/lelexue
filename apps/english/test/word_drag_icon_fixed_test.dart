import 'package:flutter/services.dart' show CachingAssetBundle, rootBundle;
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/data/speech_player.dart';
import 'package:lelexue_english/ui/en_drag_build_view.dart';
import 'package:lelexue_english/ui/word_drag_page.dart';
import 'package:material_ui/material_ui.dart';

/// EN-T-410 修好标准③：题干图标尺寸固定，检查前后一样大（不在检查后才放大）。
void main() {
  SpeechPlayer.enabled = false;
  setUp(() => (rootBundle as CachingAssetBundle).clear());

  testWidgets('词卡拖拼：检查前后题干图标尺寸与位置不变', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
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
    final icon = find.byKey(const ValueKey('word-drag-icon'));
    final sizeBefore = tester.getSize(icon);
    final topBefore = tester.getTopLeft(icon);
    final n = tester.widget<EnBuildView>(view).engine.config.slots.length;
    for (var k = 0; k < n; k++) {
      await tester.tap(
        find.descendant(
          of: find.byKey(const ValueKey('en-drag-tray')),
          matching: find.byKey(ValueKey('part-p$k')),
        ),
      );
      await tester.pump();
    }
    await tester.tap(find.text('检查'));
    await tester.pump(const Duration(milliseconds: 600));
    expect(tester.getSize(icon), sizeBefore, reason: '检查后题干图标尺寸变了');
    expect(tester.getTopLeft(icon), topBefore, reason: '检查后题干图标位置变了');
  });
}
