import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/data/speech_player.dart';
import 'package:lelexue_english/ui/en_drag_build_view.dart';
import 'package:lelexue_english/ui/listen_place_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/widgets/widgets.dart';

/// EN-T-467：听音摆放接共通字幕；没听满两遍不出现指令原文。
void main() {
  SpeechPlayer.enabled = false;
  testWidgets('听音摆放：用共通字幕，听满两遍前不显示原文', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      const MaterialApp(
        home: ListenPlacePage(assetPath: 'assets/data/pep/unit1.json'),
      ),
    );
    final view = find.byType(EnBuildView);
    for (var i = 0; i < 40 && view.evaluate().isEmpty; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 200)),
      );
      await tester.pump(const Duration(milliseconds: 100));
    }
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.byType(AudioCaption), findsOneWidget);
    expect(find.byKey(const ValueKey('listen-place-caption')), findsNothing);
    await tester.tap(find.byKey(const ValueKey('listen-place-listen')));
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('listen-place-listen')));
    await tester.pump();
    expect(find.text('看字'), findsOneWidget);
  });
}
