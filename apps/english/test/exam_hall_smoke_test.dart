import 'package:flutter/services.dart' show CachingAssetBundle, rootBundle;
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/data/speech_player.dart';
import 'package:lelexue_english/ui/exam_hall_page.dart';
import 'package:material_ui/material_ui.dart';

/// EN-T-319 R11：考场切磋页冒烟——390、1280 宽能打开、不空白，显示考官与第 1 式。
const _unit = 'assets/data/pep/unit1.json';

void main() {
  SpeechPlayer.enabled = false;
  setUp(() => (rootBundle as CachingAssetBundle).clear());
  for (final width in [390.0, 1280.0]) {
    testWidgets('考场切磋：${width.toInt()} 宽能打开、不空白', (tester) async {
      tester.view.physicalSize = Size(width, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        const MaterialApp(home: ExamHallPage(assetPath: _unit)),
      );
      final stage = find.byKey(const ValueKey('exam-hall-stage'));
      for (var i = 0; i < 25; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 200)),
        );
        await tester.pump(const Duration(milliseconds: 100));
        if (stage.evaluate().isNotEmpty) break;
      }
      expect(tester.takeException(), isNull);
      expect(stage, findsOneWidget);
      expect(find.text('检查'), findsOneWidget);
    });
  }
}
