import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/domain/sentence_tap_round.dart';

// EN-T-610：点词成句每课至少 5 题（含前面各课），句子不重复，每句都有配音。
// U1 这两句是以前就有的，配音另行补（EN-T-610 不动 U1）。
const _noAudioYet = {"Hello! I'm Mike Black.", 'Hi! My name is Wu Binbin.'};

void main() {
  final json = jsonDecode(
    File('assets/data/pep/sentence_tap.json').readAsStringSync(),
  ) as Map<String, dynamic>;
  final audio = (jsonDecode(
    File('assets/audio/audio_index.json').readAsStringSync(),
  ) as Map<String, dynamic>).keys.toSet();

  for (var u = 1; u <= 6; u++) {
    for (var l = 1; l <= 3; l++) {
      test('U$u L$l 点词成句至少 5 题', () {
        final items = sentenceTapItemsFromJson(
          json,
          'unit$u',
          lesson: l,
          count: 20,
        );
        expect(items.length, greaterThanOrEqualTo(5));
      });
    }
    test('U$u 句子不重复且都有配音', () {
      final its = (((json['units'] as Map)['unit$u'] as Map)['items'] as List);
      final en = [for (final i in its) (i as Map)['en'] as String];
      expect(en.toSet().length, en.length);
      for (final s in en.where((e) => !_noAudioYet.contains(e))) {
        expect(audio, contains(s), reason: 'U$u 句子没有配音：$s');
      }
    });
  }
}
