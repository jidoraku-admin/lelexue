import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/domain/sentence_blocks_adapter.dart';

// EN-T-666：句子积木 U1 题库只有 8 句、每局相近——补课本里的听指令句（Point to your ear. 等），池 ≥12 句，每句有中文，不同种子出不同的一局。
void main() {
  final unit = jsonDecode(
    File('assets/data/pep/unit1.json').readAsStringSync(),
  ) as Map<String, dynamic>;
  final audio = jsonDecode(
    File('assets/audio/audio_index.json').readAsStringSync(),
  ) as Map<String, dynamic>;

  test('U1 题库 ≥12 句，每句有中文和配音', () {
    final all = sentenceBlocksItemsFromUnitJson(unit, count: 1000);
    expect(all.length, greaterThanOrEqualTo(12));
    for (final i in all) {
      expect(i.zh, isNotEmpty, reason: i.sentence);
      expect(audio.containsKey(i.sentence), isTrue, reason: i.sentence);
    }
  });

  test('不同种子，一局的句子不完全一样', () {
    final sets = {
      for (var s = 0; s < 10; s++)
        sentenceBlocksItemsFromUnitJson(
          unit,
          seed: s,
        ).map((i) => i.sentence).toSet().join('|'),
    };
    expect(sets.length, greaterThan(3));
  });
}
