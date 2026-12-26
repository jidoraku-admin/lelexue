import 'package:flutter/services.dart' show CachingAssetBundle, rootBundle;
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/data/speech_player.dart';
import 'package:lelexue_english/ui/sort_box_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart';

/// EN-T-467：听词收进盒子接共通字幕；开局算听 1 遍，再点一次喇叭才可看字。
void main() {
  SpeechPlayer.enabled = false;
  setUp(() => (rootBundle as CachingAssetBundle).clear());
  testWidgets('听词收进盒子：听满两遍后才可看字', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      const MaterialApp(
        home: SortBoxPage(assetPath: 'assets/data/pep/unit4.json'),
      ),
    );
    for (var i = 0;
        i < 25 && find.byType(AudioCaption).evaluate().isEmpty;
        i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 200)),
      );
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(find.byType(AudioCaption), findsOneWidget);
    expect(find.text('看字'), findsNothing);
    await tester.tap(find.byKey(const ValueKey('sort-box-replay')));
    await tester.pump();
    expect(find.text('看字'), findsOneWidget);
  });
}
