import 'package:flutter/services.dart' show CachingAssetBundle, rootBundle;
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/data/speech_player.dart';
import 'package:lelexue_english/ui/word_drag_page.dart';
import 'package:material_ui/material_ui.dart';

/// EN-T-410 修好标准③：题干图标尺寸固定，拼完前后一样大（EN-T-463 后没有「检查」钮，改为拼完整个词前后比较）。
void main() {
  SpeechPlayer.enabled = false;
  setUp(() => (rootBundle as CachingAssetBundle).clear());

  testWidgets('词卡拖拼：检查前后题干图标尺寸与位置不变', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      const MaterialApp(
        home: WordDragPage(
          assetPath: 'assets/data/pep/unit1.json',
          revealDuration: Duration.zero,
          autoNextDelay: Duration(seconds: 30),
        ),
      ),
    );
    final area = find.byKey(const ValueKey('word-drag-build-area'));
    for (var i = 0; i < 40 && area.evaluate().isEmpty; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 200)),
      );
      await tester.pump(const Duration(milliseconds: 100));
    }
    await tester.pump(const Duration(milliseconds: 100));
    final icon = find.byKey(const ValueKey('word-drag-icon'));
    final sizeBefore = tester.getSize(icon);
    final topBefore = tester.getTopLeft(icon);
    // 点选入格：按影子字母依次点托盘里对应的字母，拼完整个词。
    final shadows = find.byWidgetPredicate(
      (w) =>
          w.key is ValueKey<String> &&
          (w.key! as ValueKey<String>).value.startsWith('shadow-s'),
    );
    final n = shadows.evaluate().length;
    for (var k = 0; k < n; k++) {
      final letter = tester.widget<Text>(find.byKey(ValueKey('shadow-s$k'))).data!;
      await tester.tap(
        find
            .descendant(
              of: find.byKey(const ValueKey('en-drag-tray')),
              matching: find.text(letter),
            )
            .first,
      );
      await tester.pump(const Duration(milliseconds: 50));
    }
    await tester.pump(const Duration(milliseconds: 600));
    expect(tester.getSize(icon), sizeBefore, reason: '拼完后题干图标尺寸变了');
    expect(tester.getTopLeft(icon), topBefore, reason: '拼完后题干图标位置变了');
  });
}
