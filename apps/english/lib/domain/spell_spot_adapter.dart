import 'dart:math';

import 'spell_spot_round.dart';

/// 易混字母：孩子常把它们写反或写混（b/d、p/q、m/n、u/n 等）。
const _confusable = {
  'b': 'd',
  'd': 'b',
  'p': 'q',
  'q': 'p',
  'm': 'n',
  'n': 'm',
  'u': 'n',
  'v': 'w',
  'w': 'v',
  'g': 'q',
  'a': 'e',
  'e': 'a',
  'i': 'l',
  'l': 'i',
  'o': 'a',
};

/// 换掉字母后恰好是另一个真单词的错形（EN-T-646）：孩子会以为没错，必须避开。
const spellSpotRealWords = {
  'month', 'smell', 'pat', 'then', 'tail', 'tell', 'same', 'beer', 'see', //
  'drew', 'dab', 'fax', 'rad', 'sum', 'tan', 'cam', 'goad', 'fest',
};

/// 找拼写错（EN-T-394 ④，EN-T-628 改进）：从单元 unitN.json 的 `words` 生成题目。
/// 只取全小写字母、长度 ≥ 3 的单词（不含空格、连字符）；每词换掉一个字母：
/// 位置随 [seed] 在非首字母里随机（有易混字母的位置优先，如 b/d、p/q、a/e），
/// 换成易混字母；没有易混字母才用同类字母（元音换元音、辅音换辅音）。
/// 不足 [minCount] 个返回 null。
List<SpellSpotItem>? spellSpotItemsFromJson(
  Map<String, dynamic> json, {
  int minCount = 4,
  int seed = 0,
}) {
  const vowels = 'aeiou';
  const consonants = 'bcdfghjklmnpqrstvwxyz';
  final rnd = Random(seed);
  final seen = <String>{};
  final out = <SpellSpotItem>[];
  for (final w in (json['words'] as List? ?? const [])) {
    final en = (w as Map)['en'] as String?;
    if (en == null || en.length < 3 || !RegExp(r'^[a-z]+$').hasMatch(en)) {
      continue;
    }
    if (!seen.add(en)) continue;
    final all = [for (var i = 1; i < en.length; i++) i];
    final conf = [
      for (final i in all)
        if (_confusable.containsKey(en[i])) i,
    ];
    final pickFrom = conf.isNotEmpty ? conf : all;
    String shown = '';
    for (var attempt = 0; attempt < 30; attempt++) {
      final idx = pickFrom[rnd.nextInt(pickFrom.length)];
      final c = en[idx];
      String next;
      if (_confusable.containsKey(c)) {
        next = _confusable[c]!;
      } else {
        final pool = vowels.contains(c) ? vowels : consonants;
        next = pool[(pool.indexOf(c) + 1 + rnd.nextInt(3)) % pool.length];
        if (next == c) next = pool[(pool.indexOf(c) + 1) % pool.length];
      }
      shown = en.substring(0, idx) + next + en.substring(idx + 1);
      if (!spellSpotRealWords.contains(shown) && !spellSpotIsWordForm(shown)) {
        break;
      }
    }
    if (spellSpotRealWords.contains(shown) || spellSpotIsWordForm(shown)) {
      // 兜底（如 pet 只能换成 pat、them 只能换成 then）：从末位往前，换成不成词的字母。
      search:
      for (final idx in all.reversed) {
        for (final n in const ['q', 'z', 'x']) {
          final cand = en.substring(0, idx) + n + en.substring(idx + 1);
          if (!spellSpotRealWords.contains(cand) &&
              !spellSpotIsWordForm(cand)) {
            shown = cand;
            break search;
          }
        }
      }
    }
    out.add(
      SpellSpotItem(
        id: en,
        word: en,
        shown: shown,
        zh: (w['zh'] as String?) ?? '',
      ),
    );
  }
  return out.length < minCount ? null : out;
}
