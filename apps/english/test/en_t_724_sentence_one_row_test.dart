import 'package:flutter/services.dart' show CachingAssetBundle, rootBundle;
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/data/speech_player.dart';
import 'package:lelexue_english/ui/en_sentence_build_view.dart';
import 'package:lelexue_english/ui/sentence_blocks_page.dart';
import 'package:lelexue_english/ui/sentence_tap_page.dart';
import 'package:material_ui/material_ui.dart';

/// EN-T-724：句子词块放同一行（用户在电脑上试用：「Point to your ear.」被拆成三个加一个）。
/// 360 与 1280 宽，Unit 1 每一句的托盘词块都在同一行（词数不多的句子）。
void main() {
  SpeechPlayer.enabled = false;
  setUp(() => (rootBundle as CachingAssetBundle).clear());
  testWidgets('句子积木：托盘词块同一行（360、1280 宽）', (tester) async {
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    tester.view.devicePixelRatio = 1;
    for (final width in [360.0, 1280.0]) {
      tester.view.physicalSize = Size(width, 900);
      await tester.pumpWidget(
        MaterialApp(
          key: ValueKey(width),
          home: const SentenceBlocksPage(
            assetPath: 'assets/data/pep/unit1.json',
          ),
        ),
      );
      final view = find.byType(EnSentenceBuildView);
      for (var i = 0; i < 40 && view.evaluate().isEmpty; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 200)),
        );
        await tester.pump(const Duration(milliseconds: 100));
      }
      final result = find.byKey(const ValueKey('sentence-blocks-result'));
      var guard = 0, checked = 0;
      while (result.evaluate().isEmpty && guard++ < 30) {
        final engine = tester.widget<EnSentenceBuildView>(view).engine;
        final n = engine.config.slots.length;
        final tops = <double>{};
        for (var k = 0; k < n; k++) {
          final part = find.byKey(ValueKey('part-p$k'));
          if (part.evaluate().isNotEmpty) {
            tops.add(tester.getRect(part).center.dy.roundToDouble());
          }
        }
        if (n <= 5) {
          expect(tops.length, 1, reason: '$width 宽 $n 个词块不在同一行：$tops');
          checked++;
        }
        for (var k = 0; k < n; k++) {
          engine.place('s$k', 'p$k');
        }
        await tester.pump();
        await tester.tap(find.text('检查'));
        await tester.pump(const Duration(milliseconds: 400));
        await tester.tap(find.byKey(const ValueKey('sentence-blocks-next')));
        await tester.pump(const Duration(milliseconds: 400));
      }
      expect(checked, greaterThan(3), reason: '$width');
    }
  });

  testWidgets('点词成句：词块牌同一行（360、1280 宽，词数不多的句子）', (tester) async {
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    tester.view.devicePixelRatio = 1;
    Finder slots() => find.byWidgetPredicate(
      (w) =>
          w.key is ValueKey<String> &&
          (w.key! as ValueKey<String>).value.startsWith('sentence-tap-slot-'),
    );
    for (final width in [360.0, 1280.0]) {
      tester.view.physicalSize = Size(width, 900);
      var checked = 0;
      // 每次重开，起始句不同（页面随机）；只核对词数不多（≤5）的句子。
      for (var round = 0; round < 24 && checked < 2; round++) {
        await tester.pumpWidget(
          MaterialApp(
            key: ValueKey('$width-$round'),
            home: const SentenceTapPage(
              assetPath: 'assets/data/pep/unit1.json',
            ),
          ),
        );
        for (var i = 0; i < 40 && slots().evaluate().isEmpty; i++) {
          await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 200)),
          );
          await tester.pump(const Duration(milliseconds: 100));
        }
        final list = slots().evaluate().toList();
        // 只核对短句（≤5 张牌、字母不多）：测试里的方块字体比真字体宽很多，长句本来就会换行。
        final letters = [
          for (final e in list)
            for (final t
                in find
                    .descendant(
                      of: find.byWidget(e.widget),
                      matching: find.byType(Text),
                    )
                    .evaluate())
              (t.widget as Text).data ?? '',
        ].join().length;
        if (list.length > 5 || letters > 12) continue;
        final tops = <double>{};
        for (final e in list) {
          tops.add(
            tester.getRect(find.byWidget(e.widget)).center.dy.roundToDouble(),
          );
        }
        expect(tops.length, 1, reason: '$width 宽 ${list.length} 张牌不在同一行：$tops');
        checked++;
      }
      expect(checked, greaterThan(0), reason: '$width 没抽到短句');
    }
  });
}
