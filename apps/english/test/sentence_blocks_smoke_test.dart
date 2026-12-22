import 'package:lelexue_english/data/speech_player.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/ui/sentence_blocks_page.dart';
import 'package:material_ui/material_ui.dart';

/// EN-T-325 冒烟：SentenceBlocksPage 能打开、不空白、不抛异常（390 / 1280 宽）。
/// 每个文件只放一个用例：同文件内多个用例共用 rootBundle 缓存，资源会偶发读不到。
void main() {
  SpeechPlayer.enabled = false;
  testWidgets('SentenceBlocksPage 在 390、1280 宽下能打开且内容不为空', (tester) async {
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    tester.view.devicePixelRatio = 1;
    final interactive = find.byWidgetPredicate(
      (w) =>
          w is GestureDetector ||
          w is InkWell ||
          w is ElevatedButton ||
          w is TextButton ||
          w is FilledButton ||
          w is IconButton ||
          w is Draggable,
    );
    for (final width in [390.0, 1280.0]) {
      tester.view.physicalSize = Size(width, 844);
      await tester.pumpWidget(
        MaterialApp(
          key: ValueKey(width),
          home: const SentenceBlocksPage(
            assetPath: 'assets/data/pep/unit1.json',
          ),
        ),
      );
      for (var i = 0; i < 40 && interactive.evaluate().isEmpty; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 200)),
        );
        await tester.pump(const Duration(milliseconds: 100));
      }
      await tester.pump(const Duration(milliseconds: 300));
      expect(tester.takeException(), isNull, reason: '$width');
      expect(find.byType(Text), findsWidgets, reason: '$width');
      expect(interactive, findsWidgets, reason: '$width');
    }
  });
}
