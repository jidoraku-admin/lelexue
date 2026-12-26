import 'package:flutter/services.dart' show CachingAssetBundle, rootBundle;
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/ui/match_clear_page.dart';
import 'package:material_ui/material_ui.dart';

/// EN-T-477：消除配对整盘棋用同一个字号，长词（grandmother）不单独缩小。
void main() {
  setUp(() => (rootBundle as CachingAssetBundle).clear());

  testWidgets('消除配对：第 2 单元所有牌面字号一致', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      const MaterialApp(
        home: MatchClearPage(
          assetPath: 'assets/data/pep/unit2.json',
          lesson: 3,
        ),
      ),
    );
    final cards = find.byWidgetPredicate(
      (w) =>
          w.key is ValueKey<String> &&
          (w.key! as ValueKey<String>).value.startsWith('match-clear-card-'),
    );
    for (var i = 0; i < 40 && cards.evaluate().isEmpty; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 200)),
      );
      await tester.pump(const Duration(milliseconds: 100));
    }
    final sizes = <double>{};
    for (final e in cards.evaluate()) {
      final text = find.descendant(
        of: find.byWidget(e.widget),
        matching: find.byType(Text),
      );
      sizes.add(tester.widget<Text>(text.first).style!.fontSize!);
    }
    expect(cards.evaluate().length, greaterThanOrEqualTo(8));
    expect(sizes.length, 1, reason: '牌面字号不一致：$sizes');
  });
}
