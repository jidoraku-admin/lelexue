/// 拼读拆分（EN-T-255，对标 A6）：把单词拆成「字母组合 ↔ 发音」一一对应的片段。
///
/// 数据来自 assets/data/phonics_u1.json（自写，不含课本原文）。纯逻辑，不依赖界面。
library;

import 'dart:convert';

/// 一个片段：字母组合与对应发音；发音为空表示该字母不发音。
class PhonicsPart {
  const PhonicsPart(this.letters, this.sound);
  final String letters;
  final String sound;
  bool get silent => sound.isEmpty;
}

class PhonicsTable {
  PhonicsTable(this._words);

  factory PhonicsTable.fromJson(String source) {
    final m = jsonDecode(source) as Map<String, dynamic>;
    final words = (m['words'] as Map<String, dynamic>).map(
      (k, v) => MapEntry(k, [
        for (final p in v as List)
          PhonicsPart(p['g'] as String, p['p'] as String),
      ]),
    );
    return PhonicsTable(words);
  }

  final Map<String, List<PhonicsPart>> _words;

  Iterable<String> get words => _words.keys;

  /// 拆分一个单词或短语，短语按空格逐词拆；词表里没有的词返回 null。
  /// 返回的每一项对应一个单词的片段列表。
  List<List<PhonicsPart>>? split(String text) {
    final tokens = text
        .split(RegExp(r'\s+'))
        .map((t) => t.replaceAll(RegExp(r"[^A-Za-z']"), ''))
        .where((t) => t.isNotEmpty)
        .toList();
    if (tokens.isEmpty) return null;
    final out = <List<PhonicsPart>>[];
    for (final t in tokens) {
      final parts = _words[t] ?? _words[t.toLowerCase()];
      if (parts == null) return null;
      out.add(parts);
    }
    return out;
  }
}
