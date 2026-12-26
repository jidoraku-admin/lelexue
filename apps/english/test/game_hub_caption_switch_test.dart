import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/data/caption_store.dart';
import 'package:lelexue_english/ui/game_hub_page.dart';
import 'package:material_ui/material_ui.dart';

/// EN-T-467：大厅里能开关听力字幕（共通契约第 4 条）。
void main() {
  testWidgets('大厅设置里的字幕开关即时生效', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: GameHubPage(assetPath: 'assets/data/no_such_unit.json'),
      ),
    );
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 300)),
    );
    await tester.pumpAndSettle();
    final before = englishCaptions.enabled;
    await tester.tap(find.byKey(const Key('hub-caption-settings')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('caption-switch')), findsOneWidget);
    await tester.tap(find.byKey(const Key('caption-switch')));
    await tester.pumpAndSettle();
    expect(englishCaptions.enabled, !before);
  });
}
