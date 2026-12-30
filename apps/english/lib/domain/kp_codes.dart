import 'dart:convert';

import 'package:flutter/services.dart';

/// 词句 → 知识点编码（EN-T-802，映射在数据文件 assets/data/pep/kp_codes.json，随册走，换册只换文件）。
class KpCodes {
  KpCodes(this.points);

  final List<KpPoint> points;

  static Future<KpCodes> load(AssetBundle bundle) async {
    final raw = jsonDecode(
      await bundle.loadString('assets/data/pep/kp_codes.json'),
    ) as Map<String, dynamic>;
    return KpCodes.fromJson(raw);
  }

  factory KpCodes.fromJson(Map<String, dynamic> raw) => KpCodes([
    for (final p in raw['points'] as List)
      KpPoint(
        point: p['point'] as String,
        code: p['code'] as String,
        name: (p['name'] as String?) ?? '',
        terms: [for (final t in p['terms'] as List) t as String],
      ),
  ]);

  /// 知识点编码对应的中文名（没有则回到编码本身）。
  String nameOf(String code) {
    for (final p in points) {
      if (p.code == code && p.name.isNotEmpty) return p.name;
    }
    return code;
  }

  static String _norm(String s) => s
      .toLowerCase()
      .replaceAll(RegExp(r"[^a-z0-9' ]+"), ' ')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();

  /// 一个词或句子属于哪个知识点编码；没有对应返回 null。
  /// 多个点都命中时取命中词最长的；[unit]（如 `u03`）给出时只看该单元的点。
  /// 本单元里没有命中时，退到其他单元（对话里会用到前面单元学过的句子）。
  String? codeOf(String text, {String? unit}) {
    final own = _codeOf(text, unit);
    return own ?? (unit == null ? null : _codeOf(text, null));
  }

  String? _codeOf(String text, String? unit) {
    final t = ' ${_norm(text)} ';
    String? best;
    var bestLen = 0;
    for (final p in points) {
      if (unit != null && !p.code.contains('.$unit.')) continue;
      for (final term in p.terms) {
        final n = _norm(term);
        if (n.isEmpty || n.length <= bestLen) continue;
        if (t.contains(' $n ') ||
            t.contains(' ${n}s ') ||
            t.contains(' ${n}es ')) {
          best = p.code;
          bestLen = n.length;
        }
      }
    }
    return best;
  }
}

class KpPoint {
  const KpPoint({
    required this.point,
    required this.code,
    required this.terms,
    this.name = '',
  });
  final String name;
  final String point;
  final String code;
  final List<String> terms;
}
