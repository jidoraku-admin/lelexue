import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lelexue_english/domain/spell_spot_adapter.dart';
import 'package:lelexue_english/domain/spell_spot_round.dart';

// EN-T-684：找拼写错——选项不含屏幕上已错写的字母，选项代入后不成另一个真单词；每次进来题目不固定。
void main() {
  for (var u = 1; u <= 6; u++) {
    test('unit$u：3 个不同选项；错写字母和会成真词的字母极少出现在选项里', () {
      var total = 0, hasBad = 0, realWord = 0, shownBad = 0;
      final data = jsonDecode(
        File('assets/data/pep/unit$u.json').readAsStringSync(),
      ) as Map<String, dynamic>;
      for (var seed = 0; seed < 40; seed++) {
        for (final it in spellSpotItemsFromJson(data, seed: seed)!) {
          final o = it.options;
          total++;
          if (spellSpotIsWordForm(it.shown)) shownBad++;
          expect(o.length, 3, reason: it.word);
          expect(o.toSet().length, 3, reason: it.word);
          expect(o, contains(it.word[it.wrongIndex]));
          if (o.contains(it.shown[it.wrongIndex])) hasBad++;
          for (final c in o) {
            if (c == it.word[it.wrongIndex]) continue;
            final form =
                it.word.substring(0, it.wrongIndex) +
                c +
                it.word.substring(it.wrongIndex + 1);
            if (spellSpotIsWordForm(form)) realWord++;
          }
        }
      }
      expect(hasBad / total, lessThan(0.2), reason: '错写字母放进选项');
      expect(realWord, 0, reason: '选项成真词或儿童不宜词');
      expect(shownBad, 0, reason: '错形成真词或儿童不宜词');
    });
  }

  test('不同种子抽到不同的一局（U6 不再永远同样 8 个词）', () {
    final data = jsonDecode(
      File('assets/data/pep/unit6.json').readAsStringSync(),
    ) as Map<String, dynamic>;
    final sets = <String>{};
    for (var seed = 1; seed <= 12; seed++) {
      final items = spellSpotItemsFromJson(data, seed: seed)!;
      final round = SpellSpotRound(items: items, questions: 8, seed: seed);
      sets.add(round.queue.map((e) => e.id).join(','));
    }
    expect(sets.length, greaterThan(3));
  });
}
