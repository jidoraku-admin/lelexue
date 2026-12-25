import 'spell_spot_round.dart';

/// 找拼写错（EN-T-394 ④）：从单元 unitN.json 的 `words` 生成题目。
/// 只取全小写字母、长度 ≥ 3 的单词（不含空格、连字符）；每词按确定规则换掉一个字母：
/// 换位 = 1 + 词长对 (词长-1) 取余（避开首字母），元音换元音、辅音换辅音，保证与原字母不同。
/// 不足 [minCount] 个返回 null。
List<SpellSpotItem>? spellSpotItemsFromJson(
  Map<String, dynamic> json, {
  int minCount = 4,
}) {
  const vowels = 'aeiou';
  const consonants = 'bcdfghjklmnpqrstvwxyz';
  final seen = <String>{};
  final out = <SpellSpotItem>[];
  for (final w in (json['words'] as List? ?? const [])) {
    final en = (w as Map)['en'] as String?;
    if (en == null || en.length < 3 || !RegExp(r'^[a-z]+$').hasMatch(en)) {
      continue;
    }
    if (!seen.add(en)) continue;
    final idx = 1 + en.length % (en.length - 1);
    final c = en[idx];
    final pool = vowels.contains(c) ? vowels : consonants;
    final next = pool[(pool.indexOf(c) + 1) % pool.length];
    out.add(
      SpellSpotItem(
        id: en,
        word: en,
        shown: en.substring(0, idx) + next + en.substring(idx + 1),
        zh: (w['zh'] as String?) ?? '',
      ),
    );
  }
  return out.length < minCount ? null : out;
}
