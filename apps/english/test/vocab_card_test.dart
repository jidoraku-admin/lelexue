import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/domain/vocab_card.dart';
import 'package:lelexue_english/ui/vocab_card_view.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  test('词汇卡与 word.tsv 逐条一致，图与音文件存在', () {
    final rows = File('../../docs/data/english-g3a-u1-entry/word.tsv')
        .readAsLinesSync()
        .skip(1)
        .where((l) => l.trim().isNotEmpty)
        .map((l) => l.split('\t'))
        .toList();
    expect(unit1VocabCards.length, rows.length);
    for (var i = 0; i < rows.length; i++) {
      final c = unit1VocabCards[i];
      expect(c.en, rows[i][0]);
      expect(c.zh, rows[i][1]);
      expect(c.isComplete, isTrue, reason: c.en);
      expect(File(c.imageAsset).existsSync(), isTrue, reason: c.imageAsset);
      expect(File(c.audioAsset).existsSync(), isTrue, reason: c.audioAsset);
    }
  });

  testWidgets('卡片显示词、义、例句，喇叭回调音频', (tester) async {
    String? played;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: VocabCardView(
            card: unit1VocabCards.first,
            onPlayAudio: (a) => played = a,
          ),
        ),
      ),
    );
    expect(find.byKey(const Key('vc-en')), findsOneWidget);
    expect(find.byKey(const Key('vc-zh')), findsOneWidget);
    expect(find.byKey(const Key('vc-example')), findsOneWidget);
    await tester.tap(find.byKey(const Key('vc-audio')));
    expect(played, unit1VocabCards.first.audioAsset);
  });
}
