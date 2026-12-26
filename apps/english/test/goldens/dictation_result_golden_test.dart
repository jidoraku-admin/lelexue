import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/data/dictation_store.dart';
import 'package:lelexue_english/data/speech_player.dart';
import 'package:lelexue_english/domain/dictation.dart';
import 'package:lelexue_english/ui/dictation_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// EN-T-400：听写结算页 golden（决定 0094）——写完一组后出统一结算页，
/// 图里有乐乐、星级、学到内容、再来一组/回到课。
/// 用存档恢复固定题组（前 5 个池内条目、停在最后一题），golden 才稳定。
void main() {
  SpeechPlayer.enabled = false;
  testWidgets('听写：写到结算页并截图', (tester) async {
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 900);

    final unit = jsonDecode(
      File('assets/data/pep/unit1.json').readAsStringSync(),
    ) as Map<String, dynamic>;
    final audio = (jsonDecode(
      File('assets/audio/audio_index.json').readAsStringSync(),
    ) as Map<String, dynamic>).keys.toSet();
    final pool = buildDictationPool(unit, audio);
    final texts = [for (final e in pool.take(5)) e.text];
    SharedPreferences.setMockInitialValues({});
    await DictationStore(
      unitCode: 'Unit 1',
    ).save(texts, [0, 1, 2, 3, 4], 4);

    await tester.runAsync(() async {
      await tester.pumpWidget(
        const MaterialApp(
          debugShowCheckedModeBanner: false,
          home: DictationPage(unitCode: 'Unit 1'),
        ),
      );
      await Future<void>.delayed(const Duration(milliseconds: 300));
    });
    await tester.pump();
    await tester.tap(find.byKey(const Key('dictation-replay'))); // 听满两遍才可翻卡
    await tester.pump();
    await tester.tap(find.byKey(const Key('dictation-flip')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('dictation-right')));
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 50)),
    );
    await tester.pump(const Duration(milliseconds: 1500));
    expect(find.byKey(const Key('dictation-done')), findsOneWidget);
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/dictation_result.png'),
    );
  });
}
