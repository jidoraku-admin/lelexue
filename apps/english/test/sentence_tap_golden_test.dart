import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart' show CachingAssetBundle, rootBundle;
import 'package:lelexue_english/ui/en_one_row.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/data/speech_player.dart';
import 'package:lelexue_english/domain/sentence_tap_round.dart';
import 'package:lelexue_english/ui/sentence_tap_page.dart';
import 'package:material_ui/material_ui.dart';

/// EN-T-398：决定 0094 验收口径——玩到结算页的截图（golden）。
void main() {
  SpeechPlayer.enabled = false;
  setUp(() => (rootBundle as CachingAssetBundle).clear());

  testWidgets('点词成句：玩到结算页（句子竖排）', (tester) async {
    tester.view.physicalSize = const Size(900, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      const MaterialApp(
        home: SentenceTapPage(assetPath: 'assets/data/pep/unit1.json', seed: 1),
      ),
    );
    for (var i = 0; i < 25; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 200)),
      );
      await tester.pump(const Duration(milliseconds: 100));
      if (find.byKey(const ValueKey('sentence-tap-zh')).evaluate().isNotEmpty) {
        break;
      }
    }
    final data = jsonDecode(
      File('assets/data/pep/sentence_tap.json').readAsStringSync(),
    ) as Map<String, dynamic>;
    final byZh = {
      for (final i in sentenceTapItemsFromJson(data, 'unit1', count: 99))
        i.zh: i,
    };
    for (var n = 0; n < 5; n++) {
      final zh = (tester.widget(
        find.byKey(const ValueKey('sentence-tap-zh')),
      ) as Text).data!;
      for (final w in byZh[zh]!.words) {
        await tester.pump(const Duration(seconds: 2));
        await tester.tap(
          find
              .descendant(of: find.byType(EnOneRow), matching: find.text(w))
              .first,
        );
        await tester.pump();
      }
      await tester.pump(const Duration(seconds: 1));
      await tester.tap(find.byKey(const ValueKey('sentence-tap-next')));
      await tester.pump(const Duration(seconds: 1));
    }
    expect(find.byKey(const ValueKey('sentence-tap-result')), findsOneWidget);
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/sentence_tap_result.png'),
    );
  });
}
