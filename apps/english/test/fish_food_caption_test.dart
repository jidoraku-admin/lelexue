import 'package:flutter/services.dart' show CachingAssetBundle, rootBundle;
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/data/speech_player.dart';
import 'package:lelexue_english/ui/fish_food_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart';

/// EN-T-467：捞食材接共通字幕；听满两遍才出现「看字」。
void main() {
  SpeechPlayer.enabled = false;
  setUp(() => (rootBundle as CachingAssetBundle).clear());

  testWidgets('捞食材：听满两遍前不能看字，两遍后出现看字', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      const MaterialApp(
        home: FishFoodPage(assetPath: 'assets/data/pep/unit4.json'),
      ),
    );
    for (var i = 0; i < 25; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 200)),
      );
      await tester.pump(const Duration(milliseconds: 100));
      if (find.byType(AudioCaption).evaluate().isNotEmpty) break;
    }
    expect(find.byType(AudioCaption), findsOneWidget);
    expect(find.text('看字'), findsNothing);
    await tester.tap(find.byKey(const ValueKey('fish-food-replay')));
    await tester.pump();
    expect(find.text('看字'), findsOneWidget);
  });
}
