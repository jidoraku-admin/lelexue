import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// 字母与阅读页里点了会读的词和句子，都必须在语音索引里有对应音频（否则点了没声音）。
void main() {
  final idx = (jsonDecode(
    File('assets/audio/audio_index.json').readAsStringSync(),
  ) as Map<String, dynamic>).keys.toSet();

  // 字母页新增、等配音工作流补音频的词（docs/data/english-audio-new-words.json）；补进索引后自动不再豁免。
  final pending = {
    for (final e in (jsonDecode(
      File('../../docs/data/english-audio-new-words.json').readAsStringSync(),
    ) as List))
      (e as Map)['text'] as String,
  };

  test('字母页例词、拼读小词、听音题词都有语音', () {
    final d = jsonDecode(
      File('assets/learn/pep/letters.json').readAsStringSync(),
    ) as Map<String, dynamic>;
    final miss = <String>{};
    for (final p in (d['pages'] as List)) {
      for (final l in (p['letters'] as List)) {
        for (final w in (l['words'] as List)) {
          if (!idx.contains(w)) miss.add(w as String);
        }
      }
      for (final w in (p['readWords'] as List? ?? const [])) {
        if (!idx.contains(w)) miss.add(w as String);
      }
      for (final q in (p['listenFirstSound'] as List? ?? const [])) {
        if (!idx.contains(q['word'])) miss.add(q['word'] as String);
      }
    }
    expect(miss.difference(pending), isEmpty);
  });

  test('Reading time 每个句子都有语音', () {
    final d = jsonDecode(
      File('assets/learn/pep/reading_time.json').readAsStringSync(),
    ) as Map<String, dynamic>;
    final list = (d['passages'] ?? d['pages']) as List;
    final miss = <String>[];
    for (final p in list) {
      for (final s in (p['sentences'] as List)) {
        if (!idx.contains(s)) miss.add(s as String);
      }
    }
    expect(miss, isEmpty);
  });
}
