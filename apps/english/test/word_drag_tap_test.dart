import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/data/speech_player.dart';
import 'package:lelexue_english/ui/en_word_drag_view.dart';
import 'package:lelexue_english/ui/word_drag_page.dart';
import 'package:material_ui/material_ui.dart';

/// EN-T-406：词卡拖拼点选入格——点块自动进下一个空槽、点已放的块退回，真点击拼完一词。
void main() {
  SpeechPlayer.enabled = false;
  testWidgets('词卡拖拼：点块入格、点已放块退回、点完检查拼对', (tester) async {
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 900);
    await tester.pumpWidget(
      const MaterialApp(
        home: WordDragPage(assetPath: 'assets/data/pep/unit1.json'),
      ),
    );
    final view = find.byType(EnWordDragView);
    for (var i = 0; i < 40 && view.evaluate().isEmpty; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 200)),
      );
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(view, findsOneWidget);
    final engine = tester.widget<EnWordDragView>(view).engine;
    final n = engine.config.slots.length;

    // 点第一个块：进 s0；再点已放的 s0：退回。
    await tester.tap(find.byKey(const ValueKey('part-p0')));
    await tester.pump();
    expect(engine.placements.keys, ['s0']);
    await tester.tap(find.byKey(const ValueKey('slot-s0')));
    await tester.pump();
    expect(engine.placements, isEmpty);

    // 按下标逐个点块：每点一个进下一个空槽，最终全对。
    for (var k = 0; k < n; k++) {
      await tester.tap(find.byKey(ValueKey('part-p$k')));
      await tester.pump();
      expect(engine.placements['s$k'], 'p$k');
    }
    await tester.tap(find.text('检查'));
    await tester.pump(const Duration(milliseconds: 400));
    expect(engine.completed, isTrue);
    expect(find.byKey(const ValueKey('word-drag-next')), findsOneWidget);
  });
}
