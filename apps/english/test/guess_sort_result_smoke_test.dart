import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/data/speech_player.dart';
import 'package:lelexue_english/ui/guess_sort_page.dart';
import 'package:material_ui/material_ui.dart';

/// EN-T-325：分拣篮玩到结算——390、1280 宽，逐个词轮流试篮子（放错回弹不扣分），
/// 每组点「下一组/看结果」，直到出现结算页。
/// 每个文件只放一个用例：同文件内多个用例共用 rootBundle 缓存，资源会偶发读不到。
void main() {
  SpeechPlayer.enabled = false;
  testWidgets('分拣篮：390、1280 宽能玩到结算', (tester) async {
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    tester.view.devicePixelRatio = 1;
    for (final width in [390.0, 1280.0]) {
      tester.view.physicalSize = Size(width, 900);
      await tester.pumpWidget(
        MaterialApp(
          key: ValueKey(width),
          home: const GuessSortPage(assetPath: 'assets/data/pep/unit1.json'),
        ),
      );
      final thing = find.byKey(const ValueKey('guess-sort-thing'));
      for (var i = 0; i < 40 && thing.evaluate().isEmpty; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 200)),
        );
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(thing, findsOneWidget, reason: '$width 整屏空白：没有待分拣的词');

      final result = find.byKey(const ValueKey('guess-sort-result'));
      final next = find.byKey(const ValueKey('guess-sort-next'));
      final baskets = find.byWidgetPredicate(
        (w) =>
            w.key is ValueKey<String> &&
            (w.key! as ValueKey<String>).value.startsWith('guess-sort-basket-'),
      );
      var turn = 0;
      for (var n = 0; n < 200 && result.evaluate().isEmpty; n++) {
        if (next.evaluate().isNotEmpty) {
          await tester.ensureVisible(next);
          await tester.tap(next, warnIfMissed: false);
        } else {
          final count = baskets.evaluate().length;
          expect(count, greaterThan(1), reason: '$width 篮子不足');
          final b = baskets.at(turn++ % count);
          await tester.ensureVisible(b);
          await tester.tap(b, warnIfMissed: false);
        }
        await tester.pump(const Duration(milliseconds: 50));
        expect(tester.takeException(), isNull, reason: '$width');
      }
      expect(result, findsOneWidget, reason: '$width 没有到结算');
    }
  });
}
