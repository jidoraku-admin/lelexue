import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/data/speech_player.dart';
import 'package:lelexue_english/ui/unit_map_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// 单元总览里 Boss、复习关写「单元闯关」，认词关不写；课页的「小测」灯名称不变。
void main() {
  testWidgets('单元总览：Boss/复习关标「单元闯关」，认词关不标', (tester) async {
    SharedPreferences.setMockInitialValues({});
    SpeechPlayer.enabled = false;
    tester.view.physicalSize = const Size(390, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      const MaterialApp(
        home: UnitMapPage(assetPath: 'assets/data/pep/unit1.json'),
      ),
    );
    for (var i = 0; i < 10; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 50)),
      );
      await tester.pump(const Duration(milliseconds: 200));
    }
    final challenge = find.textContaining('单元闯关 ·', skipOffstage: false);
    expect(challenge, findsWidgets);
    final word = find.textContaining('认词关', skipOffstage: false);
    expect(word, findsWidgets);
    expect(find.textContaining('认词关 单元闯关', skipOffstage: false), findsNothing);
    // 每个「单元闯关」条目都是 Boss 或复习关。
    for (final e in challenge.evaluate()) {
      final tile = find.ancestor(
        of: find.byWidget(e.widget),
        matching: find.byType(ListTile),
      );
      final title = tester.widget<ListTile>(tile.first).title as Text;
      expect(
        title.data!.contains('Boss') ||
            title.data!.contains('复习') ||
            title.data!.contains('补救'),
        isTrue,
        reason: title.data,
      );
    }
  });
}
