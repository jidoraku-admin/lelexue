import 'package:flutter/services.dart' show CachingAssetBundle, rootBundle;
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/data/speech_player.dart';
import 'package:lelexue_english/ui/shop_stall_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart' show DragBuildView;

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
    final view = find.byType(DragBuildView);
    for (var i = 0; i < 40 && view.evaluate().isEmpty; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 200)),
      );
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(view, findsOneWidget);
    final hint = find.byKey(const ValueKey('shop-stall-text-hint'));
    expect(hint, findsNothing);
    await tester.tap(find.byKey(const ValueKey('shop-stall-listen')));
    await tester.pump();
    expect(hint, findsOneWidget);
    expect(
      (tester.widget<Text>(hint)).data,
      startsWith('顾客说：How many '),
    );
  });
}
