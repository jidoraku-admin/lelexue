import 'package:flutter/services.dart' show CachingAssetBundle, rootBundle;
import 'package:lelexue_english/ui/en_sentence_build_view.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/data/speech_player.dart';
import 'package:lelexue_english/ui/shop_stall_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart' show Mascot;

/// EN-T-400：摆摊找零走到统一结算页，能看到乐乐、星级、下一步。
void main() {
  SpeechPlayer.enabled = false;
  setUp(() => (rootBundle as CachingAssetBundle).clear());
  testWidgets('摆摊找零：走到统一结算页', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: ShopStallPage(assetPath: 'assets/data/pep/unit6.json'),
      ),
    );
    final view = find.byType(EnSentenceBuildView);
    for (var i = 0; i < 40 && view.evaluate().isEmpty; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 200)),
      );
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(view, findsOneWidget);
    final result = find.byKey(const ValueKey('shop-stall-result'));
    var guard = 0;
    while (result.evaluate().isEmpty && guard++ < 30) {
      final engine = tester.widget<EnSentenceBuildView>(view).engine;
      final slots = engine.config.slots.map((s) => s.id).toList();
      // 摆错两次会自动收走干扰货，按序放满即可逐步摆对。
      var k = 0;
      for (final p in engine.config.parts) {
        if (k >= slots.length) break;
        if (engine.place(slots[k], p.id)) k++;
      }
      await tester.pump();
      await tester.tap(find.text('检查'));
      await tester.pump(const Duration(milliseconds: 400));
      final next = find.byKey(const ValueKey('shop-stall-next'));
      if (next.evaluate().isNotEmpty) {
        await tester.tap(next);
        await tester.pump(const Duration(milliseconds: 400));
      }
    }
    expect(result, findsOneWidget);
    expect(find.byType(Mascot), findsOneWidget);
    expect(find.byIcon(Icons.star_rounded), findsWidgets);
    expect(find.textContaining('一组'), findsOneWidget);
    expect(find.text('回到课'), findsOneWidget);
    expect(find.text('这一局学到了什么'), findsOneWidget);
  });
}
