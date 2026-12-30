import 'package:flutter/services.dart' show CachingAssetBundle, rootBundle;
import 'package:lelexue_english/ui/en_sentence_build_view.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/data/speech_player.dart';
import 'package:lelexue_english/ui/shop_stall_page.dart';
import 'package:material_ui/material_ui.dart';

/// EN-T-500：摆摊找零 U6 听第二遍后出文字提示（顾客说的话），开局不直接露答案。
void main() {
  SpeechPlayer.enabled = false;
  setUp(() => (rootBundle as CachingAssetBundle).clear());
  testWidgets('摆摊找零：再听一遍后出现文字提示', (tester) async {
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
    // EN-T-467：未听满两遍不含原文；再听一遍后出「看字」，点开见原文，价钱可见。
    expect(find.byKey(const Key('caption-locked')), findsOneWidget);
    expect(find.byKey(const Key('caption-text')), findsNothing);
    await tester.tap(find.byKey(const ValueKey('shop-stall-listen')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('caption-toggle')));
    await tester.pump();
    expect(
      (tester.widget<Text>(find.byKey(const Key('caption-text')))).data,
      startsWith('How many '),
    );
    expect(find.textContaining('元'), findsWidgets);
  });
}
