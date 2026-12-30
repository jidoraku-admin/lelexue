import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart' show CachingAssetBundle, rootBundle;
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/data/speech_player.dart';
import 'package:lelexue_english/ui/english_settlement.dart';
import 'package:lelexue_english/ui/word_drag_page.dart';
import 'package:material_ui/material_ui.dart';

/// EN-T-722：360 宽矮屏两处：①结算页按钮文字不被省略号截断；
/// ②词卡拖拼长词字母牌换到第二行时，仍在屏幕内（留出底边），不用往下滑。
void main() {
  SpeechPlayer.enabled = false;

  testWidgets('360 宽：本关结算「再玩本关」不被省略号截断', (tester) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        home: EnglishSettlement(
          firstTryCorrect: 6,
          total: 7,
          replayLabel: '再玩本关',
          learned: const [],
          onReplay: () {},
          onBack: () {},
          onNext: () {},
        ),
      ),
    );
    await tester.pumpAndSettle();
    final p = tester.renderObject<RenderParagraph>(find.text('再玩本关'));
    expect(p.didExceedMaxLines, isFalse);
  });

  for (final h in [640.0, 560.0]) {
    testWidgets('360×${h.toInt()}：词卡拖拼字母牌（含第二行）都在屏幕内', (tester) async {
      (rootBundle as CachingAssetBundle).clear();
      tester.view.physicalSize = Size(360, h);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        const MaterialApp(
          home: WordDragPage(assetPath: 'assets/data/pep/unit6.json'),
        ),
      );
      final area = find.byKey(const ValueKey('word-drag-build-area'));
      for (var i = 0; i < 40 && area.evaluate().isEmpty; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 200)),
        );
        await tester.pump(const Duration(milliseconds: 100));
      }
      final result = find.byKey(const ValueKey('word-drag-result'));
      var worst = 0.0, guard = 0;
      while (result.evaluate().isEmpty && guard++ < 40) {
        await tester.pump(const Duration(milliseconds: 2600));
        final n = find
            .byWidgetPredicate(
              (w) =>
                  w.key is ValueKey<String> &&
                  (w.key! as ValueKey<String>).value.startsWith('slot-box-'),
            )
            .evaluate()
            .length;
        for (var k = 0; k < n; k++) {
          final part = find.byKey(ValueKey('part-p$k'));
          if (part.evaluate().isNotEmpty) {
            final b = tester.getRect(part).bottom;
            if (b > worst) worst = b;
          }
        }
        for (var k = 0; k < n; k++) {
          final part = find.byKey(ValueKey('part-p$k'));
          if (part.evaluate().isNotEmpty) await tester.tap(part);
          await tester.pump();
        }
        await tester.pump(const Duration(milliseconds: 3600));
      }
      expect(worst, greaterThan(0));
      expect(worst, lessThanOrEqualTo(h - 16), reason: '字母牌底边 $worst 贴屏底');
    });
  }
}
