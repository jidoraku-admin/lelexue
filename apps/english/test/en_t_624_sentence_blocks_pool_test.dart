import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/domain/exam_gloss.dart';
import 'package:lelexue_english/domain/sentence_blocks_adapter.dart';
import 'package:lelexue_english/domain/sentence_blocks_round.dart';

// EN-T-624：句子积木每单元至少 8 句（U2、U6 原来只有 2 句），先短后长，每句有中文和配音。
void main() {
  final audio = (jsonDecode(
    File('assets/audio/audio_index.json').readAsStringSync(),
  ) as Map<String, dynamic>).keys.toSet();

  for (var u = 1; u <= 6; u++) {
    test('U$u 句子积木至少 8 句、由短到长、能整局拼完', () {
      final unit = jsonDecode(
        File('assets/data/pep/unit$u.json').readAsStringSync(),
      ) as Map<String, dynamic>;
      final items = sentenceBlocksItemsFromUnitJson(unit, seed: 3);
      expect(items.length, 8, reason: 'U$u');
      for (var i = 1; i < items.length; i++) {
        expect(
          items[i].chunks.length,
          greaterThanOrEqualTo(items[i - 1].chunks.length),
        );
      }
      for (final it in items) {
        final e = examLearnedExplanation(
          it.sentence,
          unitJson: unit,
          listenPlaceJson: const {},
          unitKey: 'unit$u',
        );
        expect(e, contains('的意思是「'), reason: it.sentence);
      }
      for (final s in (unit['blockSentences'] as List? ?? const [])) {
        expect(audio, contains(s), reason: 'U$u $s 没有配音');
      }
      // 整局拼完：每句按正确顺序放块并提交。
      final r = SentenceBlocksRound(items: items);
      var guard = 0;
      while (guard++ < 20) {
        final c = r.current.chunks;
        final used = <String>{};
        for (var i = 0; i < c.length; i++) {
          for (var k = 0; k < c.length; k++) {
            final id = 'p$k';
            if (c[k] == c[i] &&
                !used.contains(id) &&
                !r.engine.placements.values.contains(id)) {
              r.engine.place('s$i', id);
              used.add(id);
              break;
            }
          }
        }
        expect(r.submit(), isTrue, reason: r.current.sentence);
        if (r.isFinished) break;
        r.next();
      }
      expect(r.isFinished, isTrue);
    });
  }
}
