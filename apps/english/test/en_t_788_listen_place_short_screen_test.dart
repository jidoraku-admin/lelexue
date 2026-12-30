import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/data/speech_player.dart';
import 'package:lelexue_english/ui/en_drag_build_view.dart';
import 'package:lelexue_english/ui/listen_place_page.dart';
import 'package:material_ui/material_ui.dart';

/// EN-T-788：听音摆放在手机 360×640 上，5 个位置格都在屏内（最右一格不被裁），
/// 「撤回/清空/检查」在首屏内，不用往下滑。
void main() {
  SpeechPlayer.enabled = false;
  testWidgets('听音摆放 360×640：槽不被裁、检查钮在首屏', (tester) async {
    tester.view.physicalSize = const Size(360, 640);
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
    expect(tester.takeException(), isNull);
    for (final id in ['ear', 'eye', 'mouth', 'hand', 'arm']) {
      final r = tester.getRect(find.byKey(ValueKey('slot-$id')));
      expect(r.left, greaterThanOrEqualTo(0), reason: id);
      expect(r.right, lessThanOrEqualTo(360), reason: id);
    }
    for (final t in ['撤回', '清空', '检查']) {
      expect(
        tester.getRect(find.text(t)).bottom,
        lessThanOrEqualTo(640),
        reason: t,
      );
    }
  });
}
