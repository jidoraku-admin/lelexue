import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/domain/spell_spot_adapter.dart';
import 'package:lelexue_english/domain/spell_spot_round.dart';

// EN-T-628：找拼写错——错字母位置随机、优先用易混字母、一局 8 题，六个单元都能整局点对到结算。
void main() {
  Map<String, dynamic> unit(int u) =>
      jsonDecode(File('assets/data/pep/unit$u.json').readAsStringSync())
          as Map<String, dynamic>;

  test('同一个词不同种子错字母位置会变，且不是首字母', () {
    final data = {
      'words': [
        for (final w in ['grandmother', 'elephant', 'banana', 'orange'])
          {'en': w},
      ],
    };
    final positions = <String, Set<int>>{};
    for (var seed = 0; seed < 40; seed++) {
      for (final it in spellSpotItemsFromJson(data, seed: seed)!) {
        expect(it.wrongIndex, greaterThan(0));
        positions.putIfAbsent(it.word, () => {}).add(it.wrongIndex);
      }
    }
    expect(positions.values.any((p) => p.length > 1), isTrue);
  });

  test('有易混字母的词优先换成易混字母（b↔d、p↔q）', () {
    final items = spellSpotItemsFromJson({
      'words': [
        for (final w in ['bird', 'rabbit', 'pig', 'bed']) {'en': w},
      ],
    })!;
    for (final it in items) {
      final a = it.word[it.wrongIndex], b = it.shown[it.wrongIndex];
      const pairs = {
        'b': 'd',
        'd': 'b',
        'p': 'q',
        'q': 'p',
        'i': 'l',
        'a': 'e',
        'e': 'a',
        'g': 'q',
        'm': 'n',
        'n': 'm',
        'u': 'n',
        'o': 'a',
        'l': 'i',
        'v': 'w',
        'w': 'v',
      };
      expect(pairs[a], b, reason: '${it.word} → ${it.shown}');
    }
  });

  for (var u = 1; u <= 6; u++) {
    test('U$u 一局 8 题，点对错字母整局到结算', () {
      final items = spellSpotItemsFromJson(unit(u), seed: 5);
      expect(items, isNotNull, reason: 'U$u');
      final r = SpellSpotRound(items: items!, questions: 8, seed: 5);
      expect(r.total, 8, reason: 'U$u 题数');
      var guard = 0;
      while (!r.isFinished && guard++ < 20) {
        expect(r.tap(r.current!.wrongIndex), SpotMove.right);
      }
      expect(r.isFinished, isTrue);
    });
  }
}
